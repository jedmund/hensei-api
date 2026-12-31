# frozen_string_literal: true

require 'rails_helper'

RSpec.describe ExtensionVersions::CleanupJob, type: :job do
  let(:user) { create(:user) }

  def seen(version, first:, last:)
    user.extension_versions.create!(version: version, first_seen_at: first, last_seen_at: last)
  end

  it 'deletes versions unseen for 30 days and keeps ones still in use' do
    seen('51', first: 60.days.ago, last: 31.days.ago)
    in_use = seen('55', first: 60.days.ago, last: 1.day.ago)

    described_class.perform_now

    expect(UserExtensionVersion.all).to eq([in_use])
  end

  it 'is scheduled daily on the maintenance queue' do
    schedule = YAML.load_file(Rails.root.join('config/sidekiq.yml')).dig(:scheduler, :schedule)
    expect(schedule['extension_version_cleanup']).to include('class' => described_class.name, 'queue' => 'maintenance',
                                                             'cron' => '25 4 * * *')
  end
end
