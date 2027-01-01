# frozen_string_literal: true

# Every extension version a user connects from. users.last_extension_version
# holds one, so an up-to-date computer hides an outdated one.
class CreateUserExtensionVersions < ActiveRecord::Migration[8.1]
  def change
    # first_seen_at and last_seen_at stand in for timestamps
    create_table :user_extension_versions, id: :uuid do |t| # rubocop:disable Rails/CreateTableWithTimestamps
      t.references :user, type: :uuid, null: false, foreign_key: true, index: false
      t.string :version, null: false
      # store, manual, or unknown from a copy that doesn't say
      t.string :install_type, null: false, default: 'unknown'
      t.datetime :first_seen_at, null: false
      t.datetime :last_seen_at, null: false

      t.index %i[user_id version install_type], unique: true, name: 'index_user_extension_versions_on_install'
      t.index :last_seen_at
    end
  end
end
