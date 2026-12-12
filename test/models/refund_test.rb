# frozen_string_literal: true

require 'test_helper'

class RefundTest < ActiveSupport::TestCase
  def setup
    super
    @refund = refunds(:ironman_cable_adapter_4_months)
  end

  test 'destroy refund should destroy articles_refunds' do
    assert_difference 'ArticlesRefund.count', -1 do
      @refund.destroy
    end
  end

  test 'amount sums refunded articles and the stored subscription credit' do
    @refund.valid? # triggers the amount calculation
    assert_equal Money.new(2200, :eur), @refund.amount
  end

  test 'blank line quantity fails validation instead of raising' do
    @refund.articles_refunds.build(article: articles(:adapter), quantity: nil)

    assert_not_predicate @refund, :valid?
    assert_includes @refund.errors.attribute_names, :articles_refunds
  end

  test 'fixture amounts match the computed amounts' do
    Refund.find_each do |refund|
      stored = refund.amount
      refund.valid?
      assert_equal refund.amount, stored, "Refund #{refund.id}"
    end
  end

  test 'create_with_credit_note refunds an article and generates a credit note' do
    sale = sales(:ironman_deleted_article)
    article = articles(:deleted_article)

    refund = nil
    assert_difference ['Refund.count', 'ArticlesRefund.count', 'Invoice.count'], 1 do
      refund = Refund.create_with_credit_note(
        sale: sale, refund_method: payment_methods(:cash), refunder: users(:ironman),
        refund_scope: { article_ids: [article.id] }
      )
    end

    assert_predicate refund, :persisted?
    assert_equal [article.id], refund.articles_refunds.map(&:article_id)
    assert_equal Money.new(2000, :eur), refund.amount
    assert_equal 7, refund.invoice.number # next_invoice_number fixture
    assert_equal users(:ironman), refund.invoice.user
  end

  test 'create_with_credit_note cuts the subscription and prorates the credit' do
    sale = sales(:spiderman_1_year) # 1 year (50 €), starts in 2099 => not yet consumed
    subscription = subscriptions(:subscription3)
    subscription.update!(start_at: Time.zone.local(2099, 1, 15, 12))

    refund = nil
    assert_difference 'Refund.count', 1 do
      refund = Refund.create_with_credit_note(
        sale: sale, refund_method: payment_methods(:cash), refunder: users(:ironman),
        refund_scope: { refund_subscription: true }
      )
    end

    assert_predicate refund, :persisted?
    assert_predicate refund, :subscription_refunded?
    assert_equal Money.new(5000, :eur), refund.amount # nothing consumed yet => full refund
    assert_equal 5000, refund.subscription_refund_cents
    assert_not_nil subscription.reload.cancelled_at
    assert_not_predicate subscription, :refundable?
  end

  test 'create_with_credit_note rejects an empty refund' do
    refund = Refund.create_with_credit_note(
      sale: sales(:ironman_deleted_article), refund_method: payment_methods(:cash), refunder: users(:ironman)
    )

    assert_not_predicate refund, :persisted?
    assert refund.errors.added?(:base, 'Cannot create an empty refund, select at least an article or the subscription')
  end

  test 'create_with_credit_note rejects refunding an ended subscription' do
    sale = sales(:pepper_1_year) # subscription2 ended in 2023

    refund = Refund.create_with_credit_note(
      sale: sale, refund_method: payment_methods(:cash), refunder: users(:ironman),
      refund_scope: { refund_subscription: true }
    )

    assert_not_predicate refund, :persisted?
    assert refund.errors.added?(:base, 'The subscription cannot be refunded (already ended or cancelled)')
  end

  test 'create_with_credit_note prevents refunding the same article twice' do
    sale = sales(:ironman_deleted_article)
    article = articles(:deleted_article)
    args = { sale: sale, refund_method: payment_methods(:cash), refunder: users(:ironman),
             refund_scope: { article_ids: [article.id] } }

    assert_predicate Refund.create_with_credit_note(**args), :persisted?

    second = Refund.create_with_credit_note(**args)
    assert_not_predicate second, :persisted?
    assert_empty sale.refundable_article_sales
  end

  test 'create_with_credit_note rejects refunding the subscription of a sale without one' do
    refund = Refund.create_with_credit_note(
      sale: sales(:ironman_deleted_article), refund_method: payment_methods(:cash), refunder: users(:ironman),
      refund_scope: { refund_subscription: true }
    )

    assert_not_predicate refund, :persisted?
    assert refund.errors.added?(:base, 'The subscription cannot be refunded (already ended or cancelled)')
  end

  test 'create_with_credit_note rejects a refund without refund method' do
    refund = Refund.create_with_credit_note(
      sale: sales(:ironman_cable_6_months), refund_method: nil, refunder: users(:ironman),
      refund_scope: { article_ids: [articles(:cable).id] }
    )

    assert_not_predicate refund, :persisted?
    assert_predicate refund.errors[:refund_method], :present?
  end

  test 'a deleted refund method cannot be used' do
    payment_methods(:cash).soft_delete
    refund = Refund.create_with_credit_note(
      sale: sales(:ironman_deleted_article), refund_method: payment_methods(:cash), refunder: users(:ironman),
      refund_scope: { article_ids: [articles(:deleted_article).id] }
    )

    assert_not_predicate refund, :persisted?
    assert_includes refund.errors[:refund_method], 'is no longer accepted'
  end
end
