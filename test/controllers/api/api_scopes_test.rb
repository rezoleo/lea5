# frozen_string_literal: true

require 'test_helper'

module Api
  class ApiScopesTest < ActionDispatch::IntegrationTest
    def setup
      @user = users(:ironman)
      @machine = @user.machines.first
    end

    def auth(key)
      { 'Authorization' => "Bearer #{key}" }
    end

    test 'users:read and users:read_secrets only give users and their ntlm password' do
      headers = auth('Lea5_test_users_secrets')

      get api_users_path, headers: headers
      assert_response :success
      get api_user_path(@user), headers: headers
      assert response.parsed_body.key?(:ntlm_password)

      get api_machines_path, headers: headers
      assert_response :forbidden
      get api_machine_path(@machine.mac), headers: headers
      assert_response :forbidden
      get api_api_keys_path, headers: headers
      assert_response :forbidden
    end

    test 'machines:read gives only machines' do
      headers = auth('Lea5_test_machines')

      get api_machines_path, headers: headers
      assert_response :success
      get api_machine_path(@machine.mac), headers: headers
      assert_response :success

      get api_users_path, headers: headers
      assert_response :forbidden
      get api_user_path(@user), headers: headers
      assert_response :forbidden
      assert_no_difference 'Machine.count' do
        post api_machines_path, params: { username: @user.username, machine: { mac: '11:22:33:44:55:66' } },
                                headers: headers
      end
      assert_response :forbidden
      get api_api_keys_path, headers: headers
      assert_response :forbidden
    end

    test 'key without scopes is forbidden everywhere' do
      [api_users_path, api_user_path(@user), api_machines_path, api_machine_path(@machine.mac),
       api_api_keys_path].each do |path|
        get path, headers: auth('Lea5_test_none')
        assert_response :forbidden, path
      end
    end

    test 'ntlm password is hidden without users:read_secrets' do
      api_keys(:UsersSecretsReader).update!(scopes: ['users:read'])

      get api_user_path(@user), headers: auth('Lea5_test_users_secrets')
      assert_response :success
      assert_not response.parsed_body.key?(:ntlm_password)
    end
  end
end
