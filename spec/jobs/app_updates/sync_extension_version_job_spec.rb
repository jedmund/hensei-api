# frozen_string_literal: true

require 'rails_helper'

RSpec.describe AppUpdates::SyncExtensionVersionJob, type: :job do
  def release(tag, status: 200)
    stub_request(:get, described_class::RELEASE_URL)
      .to_return(status: status, body: { tag_name: tag }.to_json, headers: { 'Content-Type' => 'application/json' })
  end

  def versions
    AppUpdate.where(update_type: 'extension').order(:updated_at).pluck(:version)
  end

  before { AppUpdate.create!(update_type: 'extension', version: '52', updated_at: 1.month.ago) }

  it 'records a newer release' do
    release('build-61')
    described_class.perform_now
    expect(versions).to eq(%w[52 61])
  end

  it 'records the first release' do
    AppUpdate.delete_all
    release('build-61')
    described_class.perform_now
    expect(versions).to eq(%w[61])
  end

  it 'adds nothing for a release already recorded or older, comparing numbers' do
    %w[build-52 build-9].each do |tag|
      release(tag)
      described_class.perform_now
    end
    expect(versions).to eq(%w[52])
  end

  it 'changes nothing on a failed, unexpected or missing response' do
    release('build-61', status: 403)
    described_class.perform_now
    release('v3.0-beta')
    described_class.perform_now
    stub_request(:get, described_class::RELEASE_URL).to_return(status: 200, body: '<html>')
    described_class.perform_now
    stub_request(:get, described_class::RELEASE_URL).to_timeout
    described_class.perform_now

    expect(versions).to eq(%w[52])
  end

  it 'is scheduled hourly on the maintenance queue' do
    schedule = YAML.load_file(Rails.root.join('config/sidekiq.yml')).dig(:scheduler, :schedule)
    expect(schedule['extension_version_sync']).to include('class' => described_class.name, 'queue' => 'maintenance',
                                                          'cron' => '5 * * * *')
  end
end
