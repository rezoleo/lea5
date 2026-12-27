# frozen_string_literal: true

class FreeAccess < ApplicationRecord
  belongs_to :user

  validates :start_at, presence: true
  validates :end_at, presence: true, comparison: { greater_than: :start_at, if: :start_at }
  validates :reason, presence: true, allow_blank: false, length: { maximum: 255 }
end
