# frozen_string_literal: true

require 'rails_helper'

RSpec.describe 'Api::V1::SparkCaptures', type: :request do
  let(:owner) { create(:user, spark_capture: true) }
  let(:stranger) { create(:user, spark_capture: true) }
  let(:headers) { bearer_headers(owner).merge('Content-Type' => 'application/json') }
  let(:starts) { 1.day.ago.change(min: 0) }
  let(:window) { { gacha: 'legend', starts: jst(starts), ends: jst(2.days.from_now.change(min: 59)) } }

  # Two character weapons and one that recruits no one
  before do
    create(:weapon, granblue_id: '1040029200', recruits: '3040632000')
    create(:weapon, granblue_id: '1040029300', recruits: '3040632100')
    create(:weapon, granblue_id: '1040029400', recruits: nil)
  end

  # The game writes window times in JST as "2026/11/30 12:00"
  def jst(time)
    time.in_time_zone('Asia/Tokyo').strftime('%Y/%-m/%-d %H:%M')
  end

  def item(id, rarity: 4, type: 'weapon', moon: false)
    { id: id, type: type, rarity: rarity, moon: moon }
  end

  def draw(points:, count: 10, items: [item('1040029200')], window: self.window, as: headers)
    post '/api/v1/sparks/draws', params: { window: window, draw: { points: points, count: count, items: items } }.to_json,
                                 headers: as
  end

  def sync(points, window: self.window, observed_at: nil)
    post '/api/v1/sparks/points', params: { window: window, points: { points: points, observed_at: observed_at } }.to_json,
                                  headers: headers
  end

  describe 'POST /api/v1/sparks/draws' do
    it 'returns 401 when signed out' do
      draw(points: 10, as: { 'Content-Type' => 'application/json' })
      expect(response).to have_http_status(:unauthorized)
    end

    it 'keeps nothing for a player who turned it off' do
      owner.update!(spark_capture: false)
      draw(points: 10)

      expect(response).to have_http_status(:forbidden)
      expect(response.parsed_body['error']).to eq('spark_capture_disabled')
      expect(owner.saved_sparks).to be_empty
    end

    it 'starts an in-progress spark for the window and places the SSRs as the spark maker does' do
      draw(points: 10, items: [
             item('1040029200'),
             item('1040029300', moon: true),
             item('2040000000', type: 'summon'),
             item('1040029400'),
             item('1020301600', rarity: 2)
           ])

      spark = response.parsed_body['spark']
      expect(response).to have_http_status(:ok)
      expect(spark).to include(
        'spark_date' => starts.in_time_zone('Asia/Tokyo').to_date.iso8601,
        'pool' => 'premium', 'draws' => 10, 'missing_draws' => 0, 'in_progress' => true, 'game_points' => 10,
        'characters' => %w[1040029200], 'moons' => %w[1040029300], 'summons' => %w[2040000000]
      )
    end

    it 'counts the same draw once, from any tab or device' do
      2.times { draw(points: 10) }

      expect(owner.saved_sparks.count).to eq(1)
      spark = owner.saved_sparks.first
      expect(spark.draws).to eq(10)
      expect(spark.characters).to eq(%w[1040029200])
      expect(spark.spark_draws.count).to eq(1)
    end

    it 'adds later draws to the same spark, a repeated character as a Gold Moon' do
      draw(points: 10)
      draw(points: 11, count: 1, items: [item('1040029200')])

      spark = owner.saved_sparks.sole
      expect(spark.draws).to eq(11)
      expect(spark.characters).to eq(%w[1040029200])
      expect(spark.moons).to eq(%w[1040029200])
    end

    it 'keeps apart two draws at the same points that drew different items' do
      draw(points: 10, count: 1, items: [item('1040029200')])
      draw(points: 10, count: 1, items: [item('2040000000', type: 'summon')])

      expect(owner.saved_sparks.sole.spark_draws.count).to eq(2)
    end

    it 'counts draws it did not see from the points, as missing draws' do
      draw(points: 60)

      expect(response.parsed_body['spark']).to include('draws' => 60, 'missing_draws' => 50)
    end

    it 'starts a new spark for a new window' do
      draw(points: 10)
      later = window.merge(starts: jst(starts + 1.hour))
      draw(points: 10, window: later)

      expect(owner.saved_sparks.count).to eq(2)
    end

    it 'keeps a window whose end the game extended on the same spark' do
      draw(points: 10)
      draw(points: 20, window: window.merge(ends: jst(3.days.from_now.change(min: 59))), items: [])

      expect(owner.saved_sparks.sole.draws).to eq(20)
    end

    it 'names the gala from banner history' do
      HistoricalBanner.create!(key: 'legfest', kind: 'gala', pool: 'legend', source_key: 'test',
                               starts_at: starts, ends_at: 2.days.from_now)
      draw(points: 10)

      expect(response.parsed_body['spark']['pool']).to eq('legend')
    end

    it 'names the gala and season from the live banner running' do
      allow(BannerHistory::Kind).to receive(:at).and_return(pool: 'flash', season: 'summer')
      draw(points: 10)

      expect(response.parsed_body['spark']).to include('pool' => 'flash', 'season' => 'summer')
    end

    it 'fills in the pool and season of a spark that began as plain Premium' do
      allow(BannerHistory::Kind).to receive(:at).and_return(pool: 'premium', season: nil)
      draw(points: 10)
      allow(BannerHistory::Kind).to receive(:at).and_return(pool: 'legend', season: nil)
      draw(points: 11, count: 1)

      expect(owner.saved_sparks.sole.pool).to eq('legend')
    end

    it "puts a Classic draw on its series' pool and spark" do
      classic = { gacha: 'classic', starts: jst(starts), ends: jst(1.year.from_now), series_id: 502_041,
                  series_number: '3' }
      draw(points: 10, window: classic)

      spark = owner.saved_sparks.sole
      expect(spark.pool).to eq('classic_iii')
      expect(spark.game_spark_key).to start_with('classic:502041:')
    end

    it "never touches someone else's spark for the same window" do
      draw(points: 10, as: bearer_headers(stranger).merge('Content-Type' => 'application/json'))
      draw(points: 10)

      expect(stranger.saved_sparks.sole.spark_draws.count).to eq(1)
      expect(owner.saved_sparks.sole.spark_draws.count).to eq(1)
    end

    it 'rejects a window it cannot read' do
      draw(points: 10, window: window.merge(starts: 'tomorrow'))
      expect(response).to have_http_status(:unprocessable_content)
    end

    it 'rejects an item that is not a game id' do
      draw(points: 10, items: [item('junk')])
      expect(response).to have_http_status(:unprocessable_content)
      expect(owner.saved_sparks).to be_empty
    end
  end

  describe 'POST /api/v1/sparks/points' do
    it 'raises the draw count from points the extension did not see drawn' do
      draw(points: 10)
      sync(40)

      expect(response.parsed_body['spark']).to include('draws' => 40, 'missing_draws' => 30, 'game_points' => 40)
    end

    it 'never lowers the draw count for a reading that arrives late' do
      sync(40)
      sync(10, observed_at: 1.hour.ago.iso8601)

      expect(owner.saved_sparks.sole).to have_attributes(draws: 40, game_points: 40, exchanged_points: 0)
    end

    it 'keeps counting a draw it did not see after the player exchanges the spark' do
      draw(points: 299)
      sync(300)
      # The game makes the player exchange 300 points before drawing again
      draw(points: 10, items: [item('1040029300')])
      draw(points: 20, items: [item('2040000000', type: 'summon')])
      draw(points: 30, items: [item('1040029400')])

      spark = owner.saved_sparks.sole
      expect(spark).to have_attributes(draws: 330, game_points: 30, exchanged_points: 300, recorded_draws: 40)
      expect(response.parsed_body['spark']).to include('draws' => 330, 'missing_draws' => 290)
    end

    it 'counts an exchange seen only in the points' do
      sync(300)
      sync(0)

      expect(owner.saved_sparks.sole).to have_attributes(draws: 300, exchanged_points: 300)
    end

    it 'starts a spark from points alone, with every draw missing' do
      sync(30)

      expect(response.parsed_body['spark']).to include('draws' => 30, 'missing_draws' => 30)
    end

    it 'makes no spark from zero points' do
      sync(0)

      expect(response).to have_http_status(:ok)
      expect(response.parsed_body['spark']).to be_nil
      expect(owner.saved_sparks).to be_empty
    end
  end

  describe 'PATCH /api/v1/sparks/:id with a stale lock_version' do
    it 'is a 409 instead of erasing draws added since the spark was loaded' do
      draw(points: 10)
      spark = owner.saved_sparks.sole
      loaded = spark.lock_version
      draw(points: 11, count: 1)

      patch "/api/v1/sparks/#{spark.id}", params: { spark: { characters: [], lock_version: loaded } }.to_json,
                                          headers: headers

      expect(response).to have_http_status(:conflict)
      expect(spark.reload.characters).to eq(%w[1040029200])
    end
  end

  describe 'GET /api/v1/sparks' do
    let(:classic) do
      { gacha: 'classic', starts: jst(6.months.ago), ends: jst(6.months.from_now), series_id: 502_041, series_number: '1' }
    end

    def listed_pools
      get '/api/v1/sparks', headers: headers
      response.parsed_body['results'].pluck('pool')
    end

    it 'lists an open Classic spark by its last draw, not first' do
      travel_to(1.week.ago) { sync(7, window: classic) }
      create(:saved_spark, user: owner, spark_date: 2.days.ago.to_date, pool: 'flash')
      expect(listed_pools).to eq(%w[flash classic])

      sync(8, window: classic)
      expect(listed_pools).to eq(%w[classic flash])
      expect(response.parsed_body['results'].first['last_drawn_on'])
        .to eq(Time.current.in_time_zone('Asia/Tokyo').to_date.iso8601)
    end

    it 'keeps the order when the points are read again without a draw' do
      travel_to(1.week.ago) { sync(7, window: classic) }
      create(:saved_spark, user: owner, spark_date: 2.days.ago.to_date, pool: 'flash')
      sync(7, window: classic)

      expect(listed_pools).to eq(%w[flash classic])
    end

    it 'never dates a spark back for a draw that arrives late' do
      draw(points: 20)
      drawn = owner.saved_sparks.sole.last_drawn_at
      post '/api/v1/sparks/draws',
           params: { window: window, draw: { points: 10, count: 10, items: [item('1040029300')],
                                             observed_at: 1.hour.ago.iso8601 } }.to_json, headers: headers

      expect(owner.saved_sparks.sole).to have_attributes(recorded_draws: 20, last_drawn_at: drawn)
    end
  end
end
