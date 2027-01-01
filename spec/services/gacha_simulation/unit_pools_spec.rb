# frozen_string_literal: true

require 'rails_helper'

RSpec.describe GachaSimulation::UnitPools do
  let(:banner) do
    GachaBanner.create!(game_id: '1', starts_at: Time.current, ends_at: 1.day.from_now, fetched_at: Time.current)
  end

  def pools(series: [], season: nil, **)
    described_class.call(GachaBannerRate.new(gacha_banner: banner, season: season), series: series, **)
  end

  def on_banner(id, promotions)
    grand = WeaponSeries.find_by(slug: 'grand') || create(:weapon_series, slug: 'grand')
    create(:weapon, granblue_id: id, promotions: promotions, weapon_series: grand)
    banner.rates.create!(tab: 1, reward_id: id, rarity: 3, category: 'characterWeapon', percent: 0.01)
  end

  it 'puts an ordinary item in every pool but the Classic ones' do
    expect(pools).to eq([1, 4, 5, 6, 7, 8, 9, 10, 11])
    expect(pools(character_known: false)).to eq([])
  end

  it 'puts a Grand in the gala of the Grands it runs with' do
    expect(pools(series: ['grand'])).to eq([])
    on_banner('1090900001', [4])
    expect(pools(series: ['grand'])).to eq([4])
    on_banner('1090900002', [5])
    expect(pools(series: ['grand'])).to eq([])
    Weapon.find_by!(granblue_id: '1090900001').update!(promotions: [])
    expect(pools(series: ['grand'])).to eq([5])
  end

  it 'keeps seasonal items to their season, even a zodiac or Evoker' do
    expect(pools(season: '(Holiday)', character_known: false)).to eq([9])
    expect(pools(series: %w[zodiac yukata])).to eq([7])
    expect(pools(season: '(Something new)')).to eq([])
  end

  it 'puts zodiac and New Year items in Legend, and leaves a collab item blank' do
    expect(pools(series: ['zodiac'])).to eq([5])
    expect(pools(season: '(New Year)', character_known: false)).to eq([5])
    expect(pools(season: "(New Year's)", series: ['zodiac'])).to eq([5])
    expect(pools(series: ['collab'])).to eq([])
  end
end
