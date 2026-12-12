# frozen_string_literal: true

class AddScopesAndLastUsedAtToApiKeys < ActiveRecord::Migration[8.1]
  def change
    add_column :api_keys, :scopes, :string, array: true, default: [], null: false
    add_column :api_keys, :last_used_at, :datetime

    # Existing keys keep full access.
    up_only do
      execute <<~SQL.squish
        UPDATE api_keys SET scopes = ARRAY['machines:read', 'machines:create', 'users:read', 'users:read_secrets', 'api_keys:read']
      SQL
    end
  end
end
