# frozen_string_literal: true

module AppUpdates
  # Records the extension's latest release from GitHub, so copies installed by
  # hand learn they're behind (GET /version). Releases are tagged build-<number>
  # by the extractor's release workflow, and the number is the version.
  class SyncExtensionVersionJob < ApplicationJob
    queue_as :maintenance

    RELEASE_URL = 'https://api.github.com/repos/jedmund/hensei-extractor/releases/latest'
    TAG = /\Abuild-(\d{1,9})\z/
    TIMEOUT = 10

    # A failed or unexpected response changes nothing; the next run asks again
    def perform
      latest = latest_build
      return if latest.nil? || latest <= recorded_build

      AppUpdate.create!(update_type: 'extension', version: latest.to_s)
      Rails.logger.info "[AppUpdates] Extension version is now #{latest}"
    end

    private

    def latest_build
      response = HTTParty.get(RELEASE_URL, timeout: TIMEOUT, format: :plain,
                                           headers: { 'Accept' => 'application/vnd.github+json',
                                                      'User-Agent' => 'release-version-check' })
      return warn_skipped("HTTP #{response.code}") unless response.success?

      release = JSON.parse(response.body)
      tag = release['tag_name'].to_s if release.is_a?(Hash)
      tag.to_s[TAG, 1]&.to_i || warn_skipped('no build tag')
    rescue JSON::ParserError, HTTParty::Error, SocketError, SystemCallError, Timeout::Error, OpenSSL::SSL::SSLError => e
      warn_skipped(e.class)
    end

    def warn_skipped(reason)
      Rails.logger.warn "[AppUpdates] Extension release check skipped: #{reason}"
      nil
    end

    # The version GET /version returns
    def recorded_build
      AppUpdate.where(update_type: 'extension').order(updated_at: :desc).pick(:version).to_i
    end
  end
end
