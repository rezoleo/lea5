# frozen_string_literal: true

class SubscriptionOffer < ApplicationRecord
  has_many :sales_subscription_offers, dependent: :restrict_with_error
  has_many :sales, through: :sales_subscription_offers

  monetize :price_cents, numericality: { greater_than: 0, less_than: (2**31) / 100 }

  validates :duration, presence: true, allow_blank: false,
                       numericality: { only_integer: true, greater_than: 0, less_than: 2**31 }

  scope :sellable, -> { where(deleted_at: nil) }

  def soft_delete
    update(deleted_at: Time.zone.now) if deleted_at.nil?
  end
end
