# frozen_string_literal: true

class ApiKey < ApplicationRecord
  validates :name, presence: true, allow_blank: false

  before_create :generate_token_digest

  attr_accessor :api_key

  def self.authenticate_by_token(api_key)
    find_by api_key_digest: Digest::SHA256.hexdigest(api_key)
  end

  private

  def generate_token_digest
    @api_key = "Lea5_#{SecureRandom.base58(24)}"
    self.api_key_digest = Digest::SHA256.hexdigest(@api_key)
  end
end
