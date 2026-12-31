# frozen_string_literal: true

module ExtensionVersions
  # Nightly sweep that deletes extension versions a user no longer connects
  # from
  class CleanupJob < ApplicationJob
    queue_as :maintenance

    def perform
      deleted = UserExtensionVersion.where(last_seen_at: ...UserExtensionVersion::RETENTION.ago).in_batches.delete_all
      Rails.logger.info "[ExtensionVersions] Cleanup deleted #{deleted} versions"
    end
  end
end
