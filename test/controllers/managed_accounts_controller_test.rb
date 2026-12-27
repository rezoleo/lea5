# frozen_string_literal: true

require 'test_helper'

class ManagedAccountsControllerTest < ActionDispatch::IntegrationTest
  def setup
    super
    @admin = users(:ironman)
    @manager = users(:spiderman)
  end

  def account_params(manager_id)
    { user: { firstname: 'Avengers', lastname: 'Team', email: 'team@avengers.com', username: '~avengers',
              manager_id: manager_id } }
  end

  test 'admin creates a managed account' do
    sign_in_as @admin, ['rezoleo']
    get new_managed_account_path
    assert_response :success

    post managed_accounts_path, params: account_params(@admin.id)
    avengers = User.find_by!(username: '~avengers')
    assert_redirected_to avengers
    assert_predicate avengers, :managed?
    assert_equal @admin, avengers.manager
  end

  test 'managed account is not created with a managed account as manager' do
    sign_in_as @admin, ['rezoleo']

    assert_no_difference('User.count') { post managed_accounts_path, params: account_params(users(:shield).id) }
    assert_response :unprocessable_entity
  end

  test 'non-admin cannot create a managed account' do
    sign_in_as @manager

    assert_raises(CanCan::AccessDenied) { post managed_accounts_path, params: account_params(@admin.id) }
  end

  test 'admin edits a managed account' do
    club = users(:shield)
    sign_in_as @admin, ['rezoleo']

    patch managed_account_path(club), params: { user: { username: '~shield-agency', manager_id: @manager.id } }
    assert_redirected_to user_path('~shield-agency')
    assert_equal ['~shield-agency', @manager], [club.reload.username, club.manager]
  end

  test 'invalid edit re-renders the form on the saved username' do
    club = users(:parker_industries)
    sign_in_as @admin, ['rezoleo']
    get edit_managed_account_path(club)
    assert_response :success

    patch managed_account_path(club), params: { user: { username: '' } }
    assert_response :unprocessable_entity
    assert_select "form[action='#{managed_account_path(club)}']"
  end

  test 'a person cannot be edited as a managed account' do
    sign_in_as @admin, ['rezoleo']

    patch managed_account_path(users(:pepper)), params: { user: { firstname: 'Paul' } }
    assert_response :not_found
  end
end
