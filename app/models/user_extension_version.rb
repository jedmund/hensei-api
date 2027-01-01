# frozen_string_literal: true

# An extension version a user has connected from, and when. It tells versions
# apart, not computers: two on the same version share a row.
class UserExtensionVersion < ApplicationRecord
  # Deleted once unseen for this long (ExtensionVersions::CleanupJob)
  RETENTION = 30.days
  # How stale last_seen_at may get, so most requests write nothing
  INTERVAL = 1.hour
  # A manifest version: up to four numbers. Clients can send anything.
  FORMAT = /\A\d{1,9}(\.\d{1,9}){0,3}\z/
  INSTALL_TYPES = %w[store manual].freeze

  belongs_to :user

  scope :recent_first, -> { order(last_seen_at: :desc, id: :desc) }

  def self.record(user, version:, install_type:)
    install_type = 'unknown' unless INSTALL_TYPES.include?(install_type)
    key = { user_id: user.id, version: version, install_type: install_type }
    now = Time.current
    return if exists?(**key, last_seen_at: (now - INTERVAL)..)

    # Two requests at once can both get here
    upsert({ **key, first_seen_at: now, last_seen_at: now }, # rubocop:disable Rails/SkipsModelValidations
           unique_by: :index_user_extension_versions_on_install, update_only: :last_seen_at)
  end
end
