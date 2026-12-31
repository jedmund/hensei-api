# frozen_string_literal: true

require 'rails_helper'

RSpec.describe 'Extension version history', type: :request do
  let(:user) { create(:user) }

  def connect(version, install: nil, as: user)
    get '/api/v1/users/me', headers: bearer_headers(as).merge({ 'X-Extension-Version' => version,
                                                                'X-Extension-Install' => install }.compact)
    expect(response).to have_http_status(:ok)
  end

  def history
    user.extension_versions.order(:version, :install_type).pluck(:version, :install_type)
  end

  it 'keeps a row for each version and install type' do
    connect('61', install: 'store')
    connect('61', install: 'manual')
    connect('55')

    expect(history).to eq([%w[55 unknown], %w[61 manual], %w[61 store]])
  end

  it 'moves last_seen_at at most hourly, even when two versions alternate' do
    2.times { %w[55 61].each { |version| connect(version) } }
    seen = user.extension_versions.pluck(:version, :last_seen_at).to_h

    travel(30.minutes) { %w[55 61].each { |version| connect(version) } }
    expect(user.extension_versions.pluck(:version, :last_seen_at).to_h).to eq(seen)

    travel(2.hours) { connect('55') }
    row = user.extension_versions.find_by!(version: '55')
    expect(row.last_seen_at).to be > seen['55'] + 1.hour
    expect(row.first_seen_at).to be_within(1.second).of(seen['55'])
    expect(user.extension_versions.count).to eq(2)
  end

  it 'ignores a version that is not one, and an install type it does not know' do
    ['<script>', '6' * 40, '1.2.3.4.5', "61\nx"].each { |version| connect(version) }
    expect(history).to be_empty
    expect(user.reload.last_extension_version).to be_nil

    connect('61', install: 'somewhere')
    expect(history).to eq([%w[61 unknown]])
  end

  it 'is deleted with the user' do
    connect('61')
    expect { user.destroy! }.to change(UserExtensionVersion, :count).by(-1)
  end

  describe 'GET /api/v1/admin/users/:id' do
    before do
      connect('55', install: 'manual')
      travel(1.minute) { connect('61', install: 'store') }
    end

    it 'lists them to an admin, most recent first' do
      get "/api/v1/admin/users/#{user.id}", headers: bearer_headers(create(:user, role: 9))

      expect(response.parsed_body['extension_versions'].map { |row| row.values_at('version', 'install_type') })
        .to eq([%w[61 store], %w[55 manual]])
    end

    it 'is closed to everyone else' do
      get "/api/v1/admin/users/#{user.id}", headers: bearer_headers(create(:user))
      expect(response).not_to have_http_status(:ok)
      expect(response.body).not_to include('extension_versions')
    end
  end
end
