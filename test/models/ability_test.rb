# frozen_string_literal: true

require 'test_helper'

class AbilityTest < ActiveSupport::TestCase
  def setup
    super
    setup_user_fixtures
    setup_admin_fixtures
  end

  def setup_user_fixtures
    @user = users(:pepper)
    @user_ability = UserAbility.new(@user)
    @user_machine = @user.machines.first
    @user_subscription = @user.subscriptions.first
    @user_free_access = @user.free_accesses.first
    @user_sale = sales(:pepper_1_year)
    @other_user_sale = sales(:ironman_cable_6_months)
    @user_invoice = invoices(:sale_pepper_1_year)
    @other_user_invoice = invoices(:sale_ironman_cable_6_months)
    @user_refund = refunds(:pepper_1_year_refund)
    @other_user_refund = refunds(:ironman_cable_adapter_4_months)
    @user_refund_invoice = invoices(:refund_pepper_1_year)
    @other_user_refund_invoice = invoices(:refund_ironman_cable_4_months)
  end

  def setup_admin_fixtures
    @admin = users(:ironman)
    @admin.groups = ['rezoleo'] # runtime value, cannot be set in fixture
    @admin_ability = UserAbility.new(@admin)
    @admin_machine = @admin.machines.first
    @admin_subscription = @admin.subscriptions.first
    @admin_free_access = @admin.free_accesses.first
  end

  test 'user can read themselves' do
    assert @user_ability.can?(:read, @user)
  end

  test 'user cannot update themselves' do
    assert @user_ability.cannot?(:update, @user)
  end

  test 'user cannot destroy themselves' do
    assert @user_ability.cannot?(:destroy, @user)
  end

  test 'user cannot create a new user' do
    assert @user_ability.cannot?(:create, @user)
  end

  test 'user can read their machines' do
    assert @user_ability.can?(:read, @user_machine)
  end

  test 'user can create a new machine to themselves if place left' do
    assert @user_ability.can?(:create, @user_machine)
  end

  test 'user cannot create a new machine to themselves if no place left' do
    # Override to be configuration independent
    old_value = Object.const_get(:USER_MACHINES_LIMIT)
    silence_warnings do
      Object.const_set(:USER_MACHINES_LIMIT, 0)
    end
    assert @user_ability.cannot?(:create, @user_machine)
  ensure
    silence_warnings do
      Object.const_set(:USER_MACHINES_LIMIT, old_value)
    end
  end

  test 'user can edit their machines' do
    assert @user_ability.can?(:update, @user_machine)
  end

  test 'user can delete their machines' do
    assert @user_ability.can?(:destroy, @user_machine)
  end

  test 'user cannot interact with other users machines' do
    assert @user_ability.cannot?(:create, @admin_machine)
    assert @user_ability.cannot?(:edit, @admin_machine)
    assert @user_ability.cannot?(:destroy, @admin_machine)
  end

  test 'user can read their subscription' do
    assert @user_ability.can?(:read, @user_subscription)
    assert @user_ability.cannot?(:read, @admin_subscription)
  end

  test 'user can read their sale but not others' do
    assert @user_ability.can?(:read, @user_sale)
    assert @user_ability.cannot?(:read, @other_user_sale)
  end

  test 'user can read their invoice but not others' do
    assert @user_ability.can?(:read, @user_invoice)
    assert @user_ability.cannot?(:read, @other_user_invoice)
  end

  test 'user can read their refund but not others' do
    assert @user_ability.can?(:read, @user_refund)
    assert @user_ability.cannot?(:read, @other_user_refund)
  end

  test 'user can read their refund credit-note invoice but not others' do
    assert @user_ability.can?(:read, @user_refund_invoice)
    assert @user_ability.cannot?(:read, @other_user_refund_invoice)
  end

  test 'user cannot create a new subscription to themselves' do
    assert @user_ability.cannot?(:create, @user_subscription)
  end

  test 'user cannot edit their subscription' do
    assert @user_ability.cannot?(:edit, @user_subscription)
  end

  test 'user cannot delete their subscription' do
    assert @user_ability.cannot?(:destroy, @user_subscription)
  end

  test 'user can read their free_access' do
    assert @user_ability.can?(:read, @user_free_access)
    assert @user_ability.cannot?(:read, @admin_free_access)
  end

  test 'user cannot create a new free_access to themselves' do
    assert @user_ability.cannot?(:create, @user_free_access)
  end

  test 'user cannot edit their free_access' do
    assert @user_ability.cannot?(:edit, @user_free_access)
  end

  test 'user cannot delete their free_access' do
    assert @user_ability.cannot?(:destroy, @user_free_access)
  end

  test 'admin can do everything' do
    assert @admin_ability.can?(:manage, :all)
  end

  test 'should be able to read everything with an api key' do
    ability = ApiKeyAbility.new(api_keys(:FullAccess))
    assert ability.can?(:read, User)
    assert ability.can?(:read_secrets, User)
    assert ability.can?(:read, Machine)
  end

  test 'api key without scopes cannot do anything' do
    ability = ApiKeyAbility.new(api_keys(:NoScopes))
    assert ability.cannot?(:read, User)
    assert ability.cannot?(:read, Machine)
    assert ability.cannot?(:read, ApiKey)
  end

  test 'api key with only machines:read cannot read users or their secrets' do
    ability = ApiKeyAbility.new(api_keys(:MachinesReader))
    assert ability.can?(:read, Machine)
    assert ability.cannot?(:read, User)
    assert ability.cannot?(:read_secrets, User)
  end

  test 'should not be able to do anything without an api key' do
    assert_not ApiKeyAbility.new(nil).can?(:read, :all)
  end
end
