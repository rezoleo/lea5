# frozen_string_literal: true

class UserAbility
  include CanCan::Ability

  def initialize(user)
    return if user.blank?

    accounts = [user, *user.managed_accounts]

    can :read, User, id: user.id
    can :read, User, manager_id: user.id
    can [:read, :update, :destroy], Machine, user: accounts
    # User can create a new machine to one of their accounts if it doesn't have too many machines
    can [:create], Machine do |machine|
      accounts.include?(machine.user) && machine.user.machines.count < USER_MACHINES_LIMIT
    end

    can [:read], Subscription, sale: { client: accounts }
    can [:read], Sale, client: accounts
    can [:read], Refund, sale: { client: accounts }
    can [:read], FreeAccess, user: accounts
    can [:read], Invoice, sale: { client: accounts }
    can [:read], Invoice, refund: { sale: { client: accounts } }

    return unless user.admin?

    can :manage, :all
  end
end
