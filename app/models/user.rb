# frozen_string_literal: true

class User < ApplicationRecord
  has_one :room, dependent: :nullify
  has_many :machines, dependent: :destroy
  has_many :free_accesses, dependent: :destroy
  has_many :free_accesses_by_date, lambda {
    order(end_at: :desc)
  }, dependent: :destroy, class_name: 'FreeAccess', inverse_of: :user
  has_many :sales_as_client, class_name: 'Sale', foreign_key: 'client_id', dependent: :destroy, inverse_of: :client
  has_many :sales_as_seller, class_name: 'Sale', foreign_key: 'seller_id', dependent: :nullify, inverse_of: :seller
  has_many :refunds, foreign_key: 'refunder_id', dependent: :destroy, inverse_of: :refunder
  has_many :subscriptions, through: :sales_as_client, dependent: :destroy
  has_many :valid_subscriptions_by_date, lambda {
    where(cancelled_at: nil).order(end_at: :desc)
  }, through: :sales_as_client, dependent: :destroy, class_name: 'Subscription', source: :subscription
  belongs_to :manager, class_name: 'User', optional: true
  has_many :managed_accounts, class_name: 'User', foreign_key: 'manager_id', dependent: :nullify,
                              inverse_of: :manager

  enum :kind, { person: 'person', managed: 'managed' }, default: :person, validate: true
  attr_readonly :kind

  normalizes :email, with: ->(email) { email.strip.downcase }

  # Since the Radius MD4 hash is broken anyway (see: https://kanidm.github.io/kanidm/master/integrations/radius.html#cleartext-credential-storage)
  # we choose to store the wifi_password encrypted using Rails built-in encryption.
  # This way, we can still retrieve the original password when needed.
  # It allows us to display it in the UI when users want to connect a new device.
  encrypts :wifi_password

  validates :firstname, presence: true, allow_blank: false
  validates :lastname, presence: true, allow_blank: false
  validates :email, presence: true, format: { with: URI::MailTo::EMAIL_REGEXP }, uniqueness: true
  validates :wifi_password, presence: true, allow_blank: false
  validates :username, presence: true, uniqueness: true, allow_blank: false
  validates :username, format: { with: /\A~[a-z0-9-]+\z/, message: 'must be ~ followed by a-z, 0-9 or -' },
                       if: :managed?
  validate :room_number_must_exist
  validate :room_override_confirmed
  validate :kind_consistency

  attribute :room_override, :boolean, default: false

  before_validation :ensure_has_wifi_password

  before_save :assign_room_from_number

  # @return [Array<String>]
  attr_accessor :groups

  scope :with_internet_access, lambda {
    now = Time.current
    with_subscription = User.joins(:subscriptions)
                            .where(subscriptions: { cancelled_at: nil })
                            .where('subscriptions.start_at <= :now AND subscriptions.end_at > :now', now: now)
                            .select(:id)
    with_free_access = User.joins(:free_accesses)
                           .where('free_accesses.start_at <= :now AND free_accesses.end_at > :now', now: now)
                           .select(:id)
    where(id: with_subscription).or(where(id: with_free_access))
  }

  scope :search_by, lambda { |query|
    includes(:room).references(:rooms).where(
      'firstname ILIKE :search OR lastname ILIKE :search OR email ILIKE :search OR rooms.number ILIKE :search',
      search: "%#{sanitize_sql_like(query)}%"
    )
  }

  # Customizes the url param
  def to_param
    username
  end

  def display_name
    "#{firstname.capitalize} #{lastname.upcase}"
  end

  def display_address
    address = room.present? ? "Appartement #{room.number}\n" : ''
    "#{address}Résidence Léonard de Vinci\nAvenue Paul Langevin\n59650 Villeneuve-d'Ascq"
  end

  def current_subscription
    valid_subscriptions_by_date.first
  end

  def current_free_access
    free_accesses_by_date.first
  end

  def subscription_expiration
    current_subscription&.end_at # Safe operator, return nil if object is nil
  end

  def internet_expiration
    # .compact removes all nil from an array
    [current_subscription&.end_at, current_free_access&.end_at].compact.max
  end

  def internet_access?
    now = Time.current
    accesses = valid_subscriptions_by_date + free_accesses_by_date
    accesses.any? { |access| access.start_at <= now && now < access.end_at }
  end

  # @param [Integer] duration subscription duration in months
  # @return [Subscription, nil] an unsaved subscription record or nil when duration <= 0
  def extend_subscription(duration:)
    return if duration <= 0

    start_at = subscription_expired? ? Time.current : subscription_expiration
    subscriptions.new(start_at: start_at, end_at: start_at + duration.months)
  end

  # NTLM (MD4) hash of the Wi-Fi password used by FreeRADIUS. Requires the legacy
  # provider loaded in config/initializers/openssl_legacy.rb.
  # @return [String]
  def ntlm_password
    OpenSSL::Digest::MD4.hexdigest(wifi_password.encode('utf-16le'))
  end

  def self.upsert_from_auth_hash(auth_hash)
    user = find_or_initialize_by("#{auth_hash[:provider]}_id": auth_hash[:uid])
    user.update_from_sso(firstname: auth_hash[:info][:first_name],
                         lastname: auth_hash[:info][:last_name],
                         email: auth_hash[:info][:email],
                         username: auth_hash[:extra][:raw_info][:preferred_username])
    user.groups = auth_hash[:extra][:raw_info]['roles-LEA5']
    user.save!
    user
  end

  def update_from_sso(firstname:, lastname:, email:, username:)
    update(firstname: firstname, lastname: lastname, email: email, username: username)
  end

  def room_number
    @room_number || room&.number
  end

  def room_number=(value)
    @room_number = value&.upcase&.presence
  end

  # When a user is deactivated from SSO, we don't want to automatically delete their account in our system.
  # The legal deletion of lea5 users is handled separately from the SSO deactivation.
  def deactivate_from_sso
    return if oidc_id.nil?

    update(oidc_id: nil)
  end

  def wifi_password_visible_to?(user)
    user == self || user == manager
  end

  def admin?
    return false if groups.nil?

    groups.include?('rezoleo')
  end

  private

  def kind_consistency
    errors.add(:oidc_id, 'must be empty on a managed account') if managed? && oidc_id
    errors.add(:manager, 'can only be set on a managed account') if manager && !managed?
    errors.add(:manager, 'cannot be a managed account') if manager&.managed?
  end

  def room_number_must_exist
    return if @room_number.blank?
    return if Room.exists?(number: @room_number)

    errors.add(:room_number, 'does not exist')
  end

  def room_override_confirmed
    return if @room_number.blank? || room_override

    occupant = Room.find_by(number: @room_number)&.user
    return if occupant.nil? || occupant == self

    errors.add(:room_number, :occupied, message: "is occupied by #{occupant.display_name}")
  end

  def assign_room_from_number
    return unless defined?(@room_number)

    self.room = @room_number.blank? ? nil : Room.find_by(number: @room_number)
  end

  def subscription_expired?
    subscription_expiration.nil? || (subscription_expiration < Time.current)
  end

  def ensure_has_wifi_password
    return unless wifi_password.nil?

    self.wifi_password = "#{SecureRandom.base58(6)}-#{SecureRandom.base58(6)}-#{SecureRandom.base58(6)}"
  end
end
