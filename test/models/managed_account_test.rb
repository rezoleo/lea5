# frozen_string_literal: true

require 'test_helper'

class ManagedAccountTest < ActiveSupport::TestCase
  def setup
    super
    @manager = users(:spiderman)
    @club = users(:parker_industries)
  end

  test 'manager is optional' do
    assert_predicate users(:shield), :valid?
  end

  test 'managed username is ~ followed by a-z, 0-9 or -' do
    ['parker-industries', '~parker.industries'].each do |username|
      @club.username = username
      assert_not_predicate @club, :valid?
    end
  end

  test 'kind cannot change' do
    assert_raises(ActiveRecord::ReadonlyAttributeError) { @club.kind = :person }
  end

  test 'managed account has no oidc_id' do
    @club.oidc_id = '42'
    assert_not_predicate @club, :valid?
    assert_raises(ActiveRecord::StatementInvalid) { @club.update_column(:oidc_id, '42') } # rubocop:disable Rails/SkipsModelValidations
  end

  test 'only managed accounts have a manager' do
    person = users(:pepper)
    person.manager = @manager
    assert_not_predicate person, :valid?
    assert_raises(ActiveRecord::StatementInvalid) { person.update_column(:manager_id, @manager.id) } # rubocop:disable Rails/SkipsModelValidations
  end

  test 'manager cannot be a managed account' do
    @club.manager = users(:shield)
    assert_not_predicate @club, :valid?
  end

  test 'deleting the manager leaves the account without manager' do
    @manager.destroy!
    assert_nil @club.reload.manager
  end

  test 'manager reads the account and manages its machines' do
    ability = UserAbility.new(@manager)

    assert ability.can?(:create, @club.machines.new)
    assert ability.can?(:read, @club.sales_as_client.new)
    assert ability.cannot?(:update, @club)
    assert_equal [@club, @manager].sort_by(&:id), User.accessible_by(ability).order(:id).to_a
    assert UserAbility.new(users(:pepper)).cannot?(:read, @club)
  end

  test 'wifi password is visible to the manager only' do
    assert @club.wifi_password_visible_to?(@manager)
    assert_not @club.wifi_password_visible_to?(users(:ironman))
    assert_not users(:pepper).wifi_password_visible_to?(@manager)
  end
end
