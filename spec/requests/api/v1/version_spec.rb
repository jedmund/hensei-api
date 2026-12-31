# frozen_string_literal: true

require 'rails_helper'

RSpec.describe 'GET /api/v1/version', type: :request do
  let(:hint) { '62. Get it at granblue.team/extension' }

  before do
    AppUpdate.create!(update_type: 'extension', version: '61', updated_at: 1.day.ago)
    AppUpdate.create!(update_type: 'extension', version: '62', updated_at: 1.hour.ago)
    AppUpdate.create!(update_type: 'characters', version: '2.0', updated_at: 1.minute.ago)
  end

  def versions(extension_version = nil)
    get '/api/v1/version', headers: { 'X-Extension-Version' => extension_version }.compact
    expect(response).to have_http_status(:ok)
    response.parsed_body.transform_values { |update| update['version'] }
  end

  it 'gives builds after 61 the plain version' do
    expect(versions('62')).to eq('extension' => '62', 'characters' => '2.0')
  end

  it 'tells builds up to 61 where to get the new version' do
    expect(versions('61')).to eq('extension' => hint, 'characters' => '2.0')
    expect(versions('45')['extension']).to eq(hint)
  end

  it 'treats copies that send no version as old' do
    expect(versions['extension']).to eq(hint)
  end
end
