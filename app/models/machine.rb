# frozen_string_literal: true

class Machine < ApplicationRecord
  belongs_to :user
  has_one :ip, dependent: :nullify

  before_validation :set_ip, on: :create

  validates :name, presence: true
  VALID_MAC_REGEX = /\A((\h{2}:){5}\h{2}|(\h{2}-){5}\h{2}|(\h{2}){5}\h{2}|(\h{4}\.){2}\h{4})\z/i
  normalizes :mac, with: lambda { |mac|
    mac.match?(VALID_MAC_REGEX) ? mac.downcase.delete(':.-').scan(/../).join(':') : mac
  }
  validates :mac, format: { with: VALID_MAC_REGEX },
                  uniqueness: { unless: ->(machine) { machine.errors.include?(:mac) } }
  validates :ip, presence: true, unless: ->(machine) { machine.errors.include?(:base) }

  scope :with_internet_access, -> { where(user: User.with_internet_access) }

  scope :search_by, lambda { |query|
    where(
      'name ILIKE :search OR CAST(mac AS VARCHAR) ILIKE :search',
      search: "%#{sanitize_sql_like(query)}%"
    )
  }

  private

  def set_ip
    # Rails runs the save in a transaction hence privatizing the ip thanks to lock
    # SKIP LOCKED hides the ip from other requests while in the transaction instead of blocking

    ip = Ip.lock('FOR UPDATE SKIP LOCKED').find_by(machine_id: nil)

    errors.add('base', 'No more IPs available') if ip.nil?

    self.ip = ip
  end
end
