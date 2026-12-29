# frozen_string_literal: true

class ArticlesSale < ApplicationRecord
  belongs_to :sale
  belongs_to :article

  validates :quantity, numericality: { only_integer: true, greater_than: 0, less_than: 2**31 }

  # @return [Money]
  def total
    quantity && article ? quantity * article.price : Money.new(0)
  end
end
