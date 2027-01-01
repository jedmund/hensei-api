# frozen_string_literal: true

# Starts each user's extension history with the one version kept so far, if
# it was seen within the history's retention
class BackfillUserExtensionVersions < ActiveRecord::Migration[8.1]
  def up
    User.where(last_extension_version_at: UserExtensionVersion::RETENTION.ago..)
        .where.not(last_extension_version: nil)
        .in_batches do |users|
      rows = users.pluck(:id, :last_extension_version, :last_extension_version_at).filter_map do |id, version, seen_at|
        next unless UserExtensionVersion::FORMAT.match?(version)

        { user_id: id, version: version, install_type: 'unknown', first_seen_at: seen_at, last_seen_at: seen_at }
      end
      UserExtensionVersion.insert_all(rows) if rows.any?
    end
  end

  def down
    raise ActiveRecord::IrreversibleMigration
  end
end
