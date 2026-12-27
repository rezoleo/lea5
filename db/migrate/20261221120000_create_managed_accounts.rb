# frozen_string_literal: true

class CreateManagedAccounts < ActiveRecord::Migration[8.1]
  def change
    create_enum :user_kind, ['person', 'managed']
    add_column :users, :kind, :enum, enum_type: :user_kind, null: false, default: 'person'
    add_reference :users, :manager, foreign_key: { to_table: :users, on_delete: :nullify }

    add_check_constraint :users, "kind = 'person' OR oidc_id IS NULL", name: 'managed_users_have_no_oidc_id'
    add_check_constraint :users, "kind = 'managed' OR manager_id IS NULL", name: 'only_managed_users_have_a_manager'
  end
end
