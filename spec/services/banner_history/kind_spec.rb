# frozen_string_literal: true

require 'rails_helper'

RSpec.describe BannerHistory::Kind do
  let(:zone) { ActiveSupport::TimeZone['Asia/Tokyo'] }
  let(:promotions) { GranblueEnums::PROMOTIONS }
  # Ordinary items are offered by every main-draw promotion, Premium included
  let(:ordinary) { promotions.values_at(:Premium, :Flash, :Legend, :Halloween, :Holiday) }
  let(:id) { (1_040_900_000..).each }

  # A live banner with `ordinary` items plus `limited` items offered only by
  # one promotion, at a 6% SSR rate for galas and 3% otherwise
  def banner(starts:, ends:, gala: false, limited: {})
    rate = gala ? '0.06' : '0.03'
    record = GachaBanner.create!(game_id: SecureRandom.hex(4), starts_at: zone.parse(starts), ends_at: zone.parse(ends),
                                 fetched_at: Time.current, rarity_rates: { '1' => { '3' => rate } })
    items = Array.new(3) { ordinary } + limited.flat_map { |promotion, count| Array.new(count) { [promotions[promotion]] } }
    items.each do |list|
      weapon = create(:weapon, granblue_id: id.next.to_s, promotions: list)
      record.rates.create!(tab: 1, rarity: 3, category: 'characterWeapon', reward_id: weapon.granblue_id, percent: 0.1)
    end
    record
  end

  describe '.at' do
    it 'reads a gala and which one from its own items' do
      banner(starts: '2026-11-30 12:00', ends: '2026-12-03 19:00', gala: true, limited: { Legend: 6 })
      banner(starts: '2026-11-16 12:00', ends: '2026-11-19 19:00', gala: true, limited: { Flash: 6 })

      expect(described_class.at(zone.parse('2026-12-01 20:00'))).to eq(pool: 'legend', season: nil)
      expect(described_class.at(zone.parse('2026-11-17 10:00'))).to eq(pool: 'flash', season: nil)
    end

    it 'reads a season from enough items only it offers' do
      banner(starts: '2026-10-23 19:00', ends: '2026-10-29 12:00', limited: { Halloween: 6 })
      banner(starts: '2026-12-10 19:00', ends: '2026-12-13 19:00', limited: { Holiday: 2 })

      expect(described_class.at(zone.parse('2026-10-24 10:00'))).to eq(pool: 'premium', season: 'halloween')
      expect(described_class.at(zone.parse('2026-12-11 10:00'))).to eq(pool: 'premium', season: nil)
    end

    it 'falls back to the wiki history, with a seasonal banner named for its season' do
      HistoricalBanner.create!(key: 'h', kind: 'seasonal', pool: 'premium', name: 'Halloween 2014 - 2022',
                               source_key: 't', starts_at: zone.parse('2025-10-04 19:00'),
                               ends_at: zone.parse('2025-10-07 18:59'))

      expect(described_class.at(zone.parse('2025-10-05 10:00'))).to eq(pool: 'premium', season: 'halloween')
      expect(described_class.at(zone.parse('2020-01-01 10:00'))).to eq(pool: 'premium', season: nil)
    end
  end

  describe '.on_day' do
    it 'prefers the gala on a day with two banners' do
      banner(starts: '2026-11-24 19:00', ends: '2026-11-30 12:00')
      banner(starts: '2026-11-30 12:00', ends: '2026-12-03 19:00', gala: true, limited: { Legend: 6 })

      expect(described_class.on_day(Date.new(2026, 11, 30))).to eq(pool: 'legend', season: nil)
    end
  end
end
