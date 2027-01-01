# frozen_string_literal: true

require 'rails_helper'

RSpec.describe GachaSimulation::UnitImport do
  let(:banner) do
    GachaBanner.create!(game_id: '212300', name: 'Premium', starts_at: Time.utc(2026, 12, 31, 3), ends_at: Time.utc(2027, 1, 3, 10),
                        fetched_at: Time.utc(2026, 12, 31, 3, 5), rarity_rates: { '1' => { '3' => '0.06' } })
  end

  before do
    travel_to Time.utc(2027, 1, 1)
    [['1040030000', 'characterWeapon', true, 'Id'], ['1040030200', 'characterWeapon', true, 'Miamint'], ['2040467000', 'summon', false, nil]]
      .each do |id, category, rate_up, name|
        banner.rates.create!(tab: 1, reward_id: id, rarity: 3, category: category, percent: 0.3, rate_up: rate_up,
                             character_name: name)
      end
  end

  it "puts a weapon's max stats with the uncap its level cap belongs to" do
    grand = WeaponSeries.find_by(slug: 'grand') || create(:weapon_series, slug: 'grand')
    create(:weapon, granblue_id: '1090900001', weapon_series: grand, promotions: [5])
    banner.rates.create!(tab: 1, reward_id: '1090900001', rarity: 3, category: 'characterWeapon', percent: 0.01)
    expect(described_class.call('weapon', journal_weapon)).to eq('id' => '1040030000', 'name' => 'Ragnarok', 'status' => 'created')
    expect(Weapon.find_by!(granblue_id: '1040030000')).to have_attributes(
      name_en: 'Ragnarok', name_jp: nil, rarity: 3, element: 6, proficiency: 1, flb: true, ulb: false, max_level: 150, max_skill_level: 15,
      min_atk: 466, max_atk: nil, max_atk_flb: 3326, min_hp: 38, max_hp: nil, max_hp_flb: 289, weapon_series: grand, promotions: [5],
      release_date: Date.new(2026, 12, 31), flb_date: Date.new(2026, 12, 31), provisional: true
    )
  end

  it 'keeps the base stats of a weapon without an FLB' do
    described_class.call('weapon', journal_weapon(max_level: 100))
    expect(Weapon.find_by!(granblue_id: '1040030000'))
      .to have_attributes(flb: false, max_atk: 3326, max_atk_flb: nil, max_skill_level: 10, flb_date: nil)
  end

  it 'adds a summon with the series its page names, undated when it is not a rate-up' do
    providence = SummonSeries.find_by(slug: 'providence') || create(:summon_series, slug: 'providence', name_en: 'Providence Series')
    described_class.call('summon', journal_summon)
    expect(Summon.find_by!(granblue_id: '2040467000'))
      .to have_attributes(element: 4, max_level: 150, max_atk_flb: 3142, summon_series: providence, release_date: nil, provisional: true)
  end

  it 'adds a character and puts it on its weapon' do
    weapon = create(:weapon, granblue_id: '1040030200', recruits: nil, provisional: true, element: 5)
    expect(described_class.call('character', journal_character)['status']).to eq('created')
    character = Character.find_by!(granblue_id: '3040692000')
    expect(character).to have_attributes(
      name_en: 'Miamint', rarity: 3, element: 5, proficiency1: 1, proficiency2: 9, race1: 7, race2: nil, gender: 0, character_id: [3328],
      max_atk: 9850, max_hp: 1230, flb: false, provisional: true, release_date: Date.new(2026, 12, 31)
    )
    expect(weapon.reload).to have_attributes(recruits: '3040692000', promotions: [1, 4, 5, 6, 7, 8, 9, 10, 11])
    expect(character.game_raw_en).not_to include('user_npc_id')
  end

  it 'waits for the character before giving its weapon pools, in case it is a zodiac' do
    described_class.call('weapon', journal_weapon(id: '1040030200', series_id: '', attribute: '5'))
    weapon = Weapon.find_by!(granblue_id: '1040030200')
    expect(weapon.promotions).to eq([])
    described_class.call('character', journal_character(series_id: ['6']))
    expect(weapon.reload.promotions).to eq([5])
  end

  it "takes a seasonal character's season" do
    create(:weapon, granblue_id: '1040030200', recruits: nil, provisional: true, element: 5)
    described_class.call('character', journal_character(series_id: %w[6 2]))
    expect(Character.find_by!(granblue_id: '3040692000').season).to eq(GranblueEnums::CHARACTER_SEASONS[:Summer])
    expect(Weapon.find_by!(granblue_id: '1040030200').promotions).to eq([7])
  end

  it "ignores units that aren't on the banner, so an unreleased character is never added" do
    before = [Character.count, Weapon.count]
    expect(described_class.call('character', journal_character)['status']).to eq('ignored')
    create(:weapon, granblue_id: '1040030200', recruits: nil, provisional: true, element: 5)
    before[1] += 1
    expect(described_class.call('character', journal_character(name: 'Someone'))['status']).to eq('ignored')
    expect(described_class.call('character', journal_character(attribute: 1))['status']).to eq('ignored')
    expect(described_class.call('weapon', journal_weapon(id: '1040099900'))['status']).to eq('ignored')
    expect([Character.count, Weapon.count]).to eq(before)
  end

  it 'puts a character we already had on its new weapon, without changing the character' do
    create(:character, granblue_id: '3040692000', name_en: 'Curated')
    weapon = create(:weapon, granblue_id: '1040030200', recruits: nil, provisional: true, element: 5)
    expect(described_class.call('character', journal_character)['status']).to eq('linked')
    expect(weapon.reload.recruits).to eq('3040692000')
    expect(Character.find_by!(granblue_id: '3040692000')).to have_attributes(name_en: 'Curated', provisional: false)
  end

  it "doesn't choose between two weapons that fit" do
    banner.rates.find_by!(reward_id: '1040030000').update!(character_name: 'Miamint')
    %w[1040030000 1040030200].each { |id| create(:weapon, granblue_id: id, recruits: nil, provisional: true, element: 5) }
    expect(described_class.call('character', journal_character)['status']).to eq('ignored')
  end

  it 'leaves what the catalogue has alone' do
    weapon = create(:weapon, granblue_id: '1040030000', name_en: 'Curated')
    linked = create(:weapon, granblue_id: '1040030200', recruits: nil)
    create(:character, granblue_id: '3040692000', name_en: 'Curated')
    expect(described_class.call('weapon', journal_weapon)['status']).to eq('exists')
    expect(described_class.call('character', journal_character)['status']).to eq('ignored')
    expect([weapon.reload.name_en, linked.reload.recruits]).to eq(['Curated', nil])
  end

  it 'queues the images and refreshes the gacha catalogue only for a new unit' do
    allow(CacheEpoch).to receive(:bump)
    expect { described_class.call('weapon', journal_weapon) }.to have_enqueued_job(DownloadWeaponImagesJob)
    expect { described_class.call('weapon', journal_weapon) }.not_to have_enqueued_job(DownloadWeaponImagesJob)
    expect(CacheEpoch).to have_received(:bump).with('gacha_catalogue').once
  end

  it "stores a Japanese account's name as both names" do
    described_class.call('weapon', journal_weapon(name: 'ラグナロク', comment: '神々の終焉の名を冠する大剣。', special_skill: { 'name' => 'スカージ' }))
    expect(Weapon.find_by!(granblue_id: '1040030000')).to have_attributes(name_en: 'ラグナロク', name_jp: 'ラグナロク')
  end

  it 'refuses a page it cannot use, and stores nothing' do
    expect { described_class.call('npc', journal_character) }.to raise_error(GachaSimulation::ValidationError, /kind/)
    expect { described_class.call('weapon', []) }.to raise_error(GachaSimulation::ValidationError)
    expect { described_class.call('weapon', { 'id' => 'x' }) }.to raise_error(GachaSimulation::ValidationError, /id/)
    expect { described_class.call('weapon', journal_weapon(kind: '99')) }.to raise_error(GachaSimulation::ValidationError, /Proficiency/)
    expect(Weapon.exists?(granblue_id: '1040030000')).to be(false)
  end
end
