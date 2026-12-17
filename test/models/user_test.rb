# frozen_string_literal: true

require 'test_helper'

class UserTest < ActiveSupport::TestCase
  def setup
    super
    @user = users(:ironman)
    @auth_hash = { provider: 'oidc',
                   uid: '111111111111111111',
                   info: { first_name: 'John',
                           last_name: 'Doe',
                           email: 'john@doe.com' },
                   extra: { raw_info: { preferred_username: 'john-doe' } } }
  end

  test 'user is valid' do
    assert_predicate @user, :valid?
  end

  test "names can't be nil" do
    @user.firstname = nil
    assert_not_predicate @user, :valid?
    @user.firstname = 'Paul'
    @user.lastname = nil
    assert_not_predicate @user, :valid?
  end

  test "names can't be empty" do
    @user.firstname = '      '
    assert_not_predicate @user, :valid?
    @user.firstname = 'Paul'
    @user.lastname = '         '
    assert_not_predicate @user, :valid?
  end

  test "email can't be nil" do
    @user.email = nil
    assert_not_predicate @user, :valid?
  end

  test 'email must be of a valid format' do
    valid_emails = ['users@example.com', 'USER@foo.COM', 'A_US_ER@foo.bar.org', 'first.last@foo.jp',
                    'alice+bob@baz.cn', 'user.name@example']
    invalid_emails = ['user@example,com', 'user_at_foo.org', 'foo@bar_baz.com', 'foo@bar+baz.com', 'foo@bar..com',
                      '    ']

    valid_emails.each do |valid_email|
      @user.email = valid_email
      assert_predicate @user, :valid?, "#{valid_email.inspect} should be valid"
    end

    invalid_emails.each do |invalid_email|
      @user.email = invalid_email
      assert_not_predicate @user, :valid?, "#{invalid_email.inspect} should be invalid"
    end
  end

  test 'email should be unique' do
    duplicate_user = @user.dup
    @user.save
    assert_not_predicate duplicate_user, :valid?
  end

  test 'email should be downcase on save' do
    @user.email = 'PauL.MarCEl@gMAIl.COm'
    @user.save
    assert_equal 'paul.marcel@gmail.com', @user.email
  end

  test 'room can be nil' do
    user = users(:spiderman)
    assert_nil user.room
    assert_predicate user, :valid?
  end

  test 'user can have a room association' do
    assert_equal rooms(:room_a109a), @user.room
  end

  test 'destroying a user nullifies the associated room user_id' do
    room = rooms(:room_a109a)
    user = users(:hulk)
    room.update!(user: user)

    assert_difference 'User.count', -1 do
      user.destroy!
    end

    room.reload
    assert_nil room.user_id
    assert Room.exists?(room.id)
  end

  test 'room number must exist' do
    @user.room_number = 'A999'
    assert_not_predicate @user, :valid?
  end

  test 'saving without setting room_number keeps the room' do
    room = @user.room
    User.find(@user.id).save!
    assert_equal room, @user.reload.room
  end

  test 'taking an occupied room requires confirmation' do
    other = User.where.not(id: @user.id).joins(:room).first
    @user.room_number = other.room.number
    assert_not_predicate @user, :valid?

    @user.room_override = true
    assert @user.save
    assert_nil other.reload.room
  end

  test "username can't be empty" do
    @user.username = ' '
    assert_not_predicate @user, :valid?
  end

  test 'username should be unique' do
    duplicate_user = @user.dup
    @user.save
    duplicate_user.username = @user.username.upcase
    assert_not_predicate duplicate_user, :valid?
  end

  test 'username should not be generated if already set' do
    @user.firstname = 'Paul'
    @user.lastname = 'Marcel'
    @user.username = 'custom-username'
    @user.save
    assert_equal 'custom-username', @user.username
  end

  test 'wifi_password should be generated on save' do
    @user.wifi_password = nil
    @user.save
    assert_not_nil @user.wifi_password
  end

  test 'wifi_password should not be generated if already set' do
    @user.wifi_password = 'custom-password'
    @user.save
    assert_equal 'custom-password', @user.wifi_password
  end

  test "wifi_password can't be empty" do
    @user.wifi_password = '    '
    assert_not_predicate @user, :valid?
  end

  test 'wifi_password should be unique' do
    duplicate_user = @user.dup
    @user.save
    duplicate_user.wifi_password = @user.wifi_password.upcase
    assert_not_predicate duplicate_user, :valid?
  end

  test 'ntlm_password returns expected md4 hash' do
    assert_equal '7a21990fcd3d759941e45c490f143d5f', @user.ntlm_password
  end

  test 'should create new user from auth hash' do
    assert_difference 'User.count', 1 do
      created_user = User.upsert_from_auth_hash(@auth_hash)
      assert_equal 'John', created_user.firstname
      assert_equal 'Doe', created_user.lastname
      assert_equal 'john@doe.com', created_user.email
      assert_nil created_user.room
      assert_equal '111111111111111111', created_user.oidc_id
    end
  end

  test 'should return existing user from auth hash' do
    @user.update(oidc_id: '111111111111111111')
    @user.save

    assert_difference 'User.count', 0 do
      updated_user = User.upsert_from_auth_hash(@auth_hash)
      assert_equal @user.id, updated_user.id
    end
  end

  test 'should update existing user from auth hash' do
    @user.update(oidc_id: '111111111111111111')
    @user.save

    User.upsert_from_auth_hash(@auth_hash)
    @user.reload

    assert_equal 'John', @user.firstname
    assert_equal 'Doe', @user.lastname
    assert_equal 'john@doe.com', @user.email
    assert_equal '111111111111111111', @user.oidc_id
  end

  test 'deactivate_from_sso should clear oidc_id without changing email or username' do
    old_email = @user.email
    old_username = @user.username
    @user.update!(oidc_id: '111111111111111111')

    @user.deactivate_from_sso
    @user.reload

    assert_nil @user.oidc_id
    assert_equal old_email, @user.email
    assert_equal old_username, @user.username
  end

  test 'deactivate_from_sso should do nothing when oidc_id is nil' do
    @user.update!(oidc_id: nil)

    @user.deactivate_from_sso
    @user.reload

    assert_nil @user.oidc_id
  end

  test 'current_subscription is nil when user has no subscriptions' do
    @user.sales_as_client.destroy_all
    @user.subscriptions.destroy_all
    @user.save

    assert_nil @user.current_subscription
  end

  # test 'current_subscription is nil when user has cancelled subscription' do
  #   @user.subscriptions.destroy_all
  #   @user.save
  #
  #   @user.subscriptions.create!(start_at: Time.current, end_at: 1.month.from_now, cancelled_at: Time.current)
  #   assert_nil @user.current_subscription
  # end
  #
  # test 'current_subscription is last non cancelled subscription' do
  #   @user.subscriptions.destroy_all
  #   @user.save
  #
  #   current_subscription = @user.subscriptions.create!(start_at: 2.months.ago, end_at: 1.month.ago)
  #   @user.subscriptions.create!(start_at: Time.current, end_at: 1.month.from_now, cancelled_at: Time.current)
  #   assert_equal current_subscription, @user.current_subscription
  # end
  #
  # test 'current_subscription is correct when user has valid, cancelled and expired subscriptions' do
  #   @user.subscriptions.destroy_all
  #   @user.save
  #
  #   # expired
  #   @user.subscriptions.create!(start_at: 2.months.ago, end_at: 1.month.ago)
  #   current = @user.subscriptions.create!(start_at: Time.current, end_at: 1.month.from_now)
  #   # cancelled
  #   @user.subscriptions.create!(start_at: 1.month.from_now, end_at: 2.months.from_now, cancelled_at: Time.current)
  #   assert_equal @user.current_subscription, current
  # end
  #
  # test 'current_subscription is the last valid subscription' do
  #   @user.subscriptions.destroy_all
  #   @user.save
  #
  #   @user.subscriptions.create!(start_at: Time.current, end_at: 2.months.from_now)
  #   last_valid = @user.subscriptions.create!(start_at: 2.months.from_now, end_at: 4.months.from_now)
  #   assert_equal @user.current_subscription, last_valid
  # end
  #
  # test 'when extending a nil subscription expiration, it should be now + duration' do
  #   freeze_time
  #   @user.subscriptions.destroy_all
  #   @user.save
  #
  #   assert_nil @user.subscription_expiration
  #
  #   assert_difference 'Subscription.count', 1 do
  #     @user.extend_subscription(duration: 3)
  #     @user.save
  #   end
  #   assert_equal 3.months.from_now, @user.subscription_expiration
  # end
  #
  # test 'when extending a valid subscription expiration, it should be extend by duration' do
  #   freeze_time
  #   @user.subscriptions.destroy_all
  #   @user.save
  #
  #   old_expiration = 1.month.from_now
  #   @user.subscriptions.create(start_at: 1.month.ago, end_at: old_expiration)
  #
  #   assert_equal old_expiration, @user.subscription_expiration
  #
  #   assert_difference 'Subscription.count', 1 do
  #     @user.extend_subscription(duration: 3)
  #     @user.save
  #   end
  #   assert_equal old_expiration + 3.months, @user.subscription_expiration
  # end
  #
  # test 'when extending an expired subscription expiration, it should be now + duration' do
  #   freeze_time
  #   @user.subscriptions.destroy_all
  #   @user.save
  #
  #   expired_expiration = 1.month.ago
  #   @user.subscriptions.create(start_at: 2.months.ago, end_at: expired_expiration)
  #
  #   assert_equal expired_expiration, @user.subscription_expiration
  #
  #   assert_difference 'Subscription.count', 1 do
  #     @user.extend_subscription(duration: 3)
  #     @user.save
  #   end
  #   assert_equal 3.months.from_now, @user.subscription_expiration
  # end
  #
  # test 'when cancelling user with zero subscriptions, do nothing' do
  #   freeze_time
  #
  #   @user.subscriptions.destroy_all
  #   @user.save
  #
  #   @user.cancel_current_subscription!
  #   assert_nil @user.subscription_expiration
  # end
  #
  # test 'when cancelling an expired subscription, it should cancel it' do
  #   freeze_time
  #   @user.subscriptions.destroy_all
  #   @user.save
  #
  #   expired_subscription = @user.subscriptions.create(start_at: 2.months.ago, end_at: 1.month.ago)
  #   assert_equal expired_subscription.end_at, @user.subscription_expiration
  #
  #   @user.cancel_current_subscription!
  #   assert_nil @user.subscription_expiration
  # end
  #
  # test 'when cancelling a valid subscription, it should be reduced by duration' do
  #   freeze_time
  #   @user.subscriptions.destroy_all
  #   @user.save
  #
  #   previous_valid_subscription = @user.subscriptions.create(start_at: 2.months.ago, end_at: 1.month.from_now)
  #   current_subscription = @user.subscriptions.create(start_at: 1.month.from_now, end_at: 3.months.from_now)
  #
  #   assert_equal current_subscription.end_at, @user.subscription_expiration
  #
  #   @user.cancel_current_subscription!
  #   assert_equal previous_valid_subscription.end_at, @user.subscription_expiration
  # end
  #
  # test 'when cancelling a subscription, it should not be deleted' do
  #   freeze_time
  #   @user.subscriptions.create(start_at: 1.month.from_now, end_at: 3.months.from_now)
  #
  #   assert_no_difference 'Subscription.count' do
  #     @user.cancel_current_subscription!
  #   end
  # end
  #
  # test 'free_access should not impact starting date of subscription' do
  #   freeze_time
  #   @user.subscriptions.destroy_all
  #   @user.free_accesses.destroy_all
  #   @user.reload
  #   assert_nil @user.current_subscription
  #   assert_nil @user.current_free_access
  #
  #   @user.free_accesses.create(start_at: Time.current, end_at: 5.months.from_now, reason: 'Good doggo')
  #   @user.extend_subscription(duration: 3)
  #   @user.save
  #
  #   assert_equal 5.months.from_now, @user.current_free_access.end_at
  #   assert_equal 3.months.from_now, @user.subscription_expiration
  # end

  # test 'internet expiration should be the max between free_access and subscription' do
  #   freeze_time
  #   @user.subscriptions.destroy_all
  #   @user.free_accesses.destroy_all
  #   @user.reload
  #   assert_nil @user.current_subscription
  #   assert_nil @user.current_free_access
  #
  #   @user.free_accesses.create(start_at: Time.current, end_at: 5.months.from_now, reason: 'Good kitty')
  #   @user.extend_subscription(duration: 3)
  #   @user.save
  #
  #   assert_equal 5.months.from_now, @user.internet_expiration
  # end

  test 'internet expiration should be nil when no free_access or subscription' do
    @user.sales_as_client.destroy_all
    @user.free_accesses.destroy_all
    @user.reload
    assert_nil @user.current_subscription
    assert_nil @user.current_free_access

    assert_nil @user.internet_expiration
  end

  test 'with_internet_access matches internet_access? with only expired fixtures' do
    subscriptions(:subscription3).update!(start_at: 2.years.ago, end_at: 1.year.ago)

    assert_empty User.with_internet_access
    assert_internet_access_parity
  end

  test 'with_internet_access includes a user with a live subscription' do
    assert_includes User.with_internet_access, users(:spiderman)
    assert_internet_access_parity
  end

  test 'with_internet_access excludes a user whose live subscription is cancelled' do
    subscriptions(:subscription3).update!(cancelled_at: Time.current)

    assert_not_includes User.with_internet_access, users(:spiderman)
    assert_internet_access_parity
  end

  test 'with_internet_access includes a user with only a live free access' do
    free_accesses(:one).update!(end_at: 1.year.from_now)

    assert_includes User.with_internet_access, @user
    assert_internet_access_parity
  end

  test 'with_internet_access includes a user with a live free access and a cancelled subscription' do
    subscriptions(:subscription1).update!(end_at: 1.year.from_now, cancelled_at: Time.current)
    free_accesses(:one).update!(end_at: 1.year.from_now)

    assert_includes User.with_internet_access, @user
    assert_internet_access_parity
  end

  test 'with_internet_access excludes a user whose subscription and free access have both expired' do
    assert_not_includes User.with_internet_access, @user
    assert_internet_access_parity
  end

  test 'with_internet_access treats an expiration in the past second as expired' do
    subscriptions(:subscription1).update!(end_at: 1.second.ago)

    assert_not_includes User.with_internet_access, @user
    assert_internet_access_parity
  end

  test 'with_internet_access excludes accesses that have not started yet' do
    subscriptions(:subscription3).update!(start_at: 1.day.from_now)
    free_accesses(:one).update!(start_at: 1.day.from_now, end_at: 1.month.from_now)

    assert_not_includes User.with_internet_access, users(:spiderman)
    assert_not_includes User.with_internet_access, @user
    assert_internet_access_parity
  end

  test 'clearing room_number frees the room' do
    room = @user.room
    @user.room_number = nil
    @user.save!

    assert_nil @user.reload.room
    assert_nil room.reload.user
  end

  test 'a user with sales cannot be destroyed' do
    assert_not @user.destroy
    assert User.exists?(@user.id)
  end

  test 'destroying a refunder keeps their refunds' do
    refund = refunds(:pepper_1_year_refund)
    refunder = users(:hulk)
    refund.update_column(:refunder_id, refunder.id) # rubocop:disable Rails/SkipsModelValidations

    refunder.destroy!

    assert_nil refund.reload.refunder
  end

  private

  # Assert the SQL scope selects exactly the users that the Ruby predicate accepts.
  def assert_internet_access_parity
    expected = User.all.to_a.select(&:internet_access?).map(&:id).sort
    actual = User.with_internet_access.pluck(:id).sort

    assert_equal expected, actual, 'with_internet_access disagrees with internet_access?'
  end
end
