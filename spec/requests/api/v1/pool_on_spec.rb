# frozen_string_literal: true

require 'rails_helper'

RSpec.describe 'GET /api/v1/gacha/pool_on', type: :request do
  it "returns the day's pool and season" do
    allow(BannerHistory::Kind).to receive(:on_day).with(Date.new(2026, 11, 30)).and_return(pool: 'legend', season: nil)

    get '/api/v1/gacha/pool_on', params: { date: '2026-11-30' }

    expect(response).to have_http_status(:ok)
    expect(response.parsed_body).to eq('pool' => 'legend', 'season' => nil)
  end

  it 'rejects a date it cannot read' do
    get '/api/v1/gacha/pool_on', params: { date: 'soon' }
    expect(response).to have_http_status(:unprocessable_content)
  end
end
