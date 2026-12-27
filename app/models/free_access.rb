# frozen_string_literal: true

class FreeAccess < ApplicationRecord
  belongs_to :user

  validates :start_at, presence: true
  validates :end_at, comparison: { greater_than: :start_at, if: :start_at }
  validates :reason, presence: true, length: { maximum: 255 }
end
