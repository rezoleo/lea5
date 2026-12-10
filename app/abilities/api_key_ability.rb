# frozen_string_literal: true

class ApiKeyAbility
  include CanCan::Ability

  def initialize(api_key)
    return if api_key.blank?

    scopes = api_key.scopes

    can :read, Machine if scopes.include?('machines:read')
    can :read, User if scopes.include?('users:read')
    can :read_secrets, User if scopes.include?('users:read_secrets')
    can :read, ApiKey if scopes.include?('api_keys:read')

    return unless scopes.include?('machines:create')

    can [:create], Machine do |machine|
      machine.user.machines.count < USER_MACHINES_LIMIT
    end
  end
end
