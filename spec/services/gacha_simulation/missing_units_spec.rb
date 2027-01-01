# frozen_string_literal: true

require 'rails_helper'

RSpec.describe GachaSimulation::MissingUnits do
  let(:banner) do
    GachaSimulation::BannerImport.call(gacha_banner_payload)
    GachaBanner.last
  end

  it 'lists missing weapons and summons, and where each rarity of character starts' do
    %w[3040900000 3030900000 3020900000 3040999001].each { |id| create(:character, granblue_id: id) }
    create(:weapon, granblue_id: '1040000002')
    create(:summon, granblue_id: '2040000001')
    missing = described_class.call(banner)
    expect(missing['weapons']).to eq(%w[1020000001 1020000002 1030000001 1030000002 1040000001])
    expect(missing['summons']).to eq(%w[2020000001 2030000001])
    expect(missing['characters']).to contain_exactly({ 'next_id' => '3040901000', 'count' => 1 },
                                                     { 'next_id' => '3030901000', 'count' => 1 },
                                                     { 'next_id' => '3020901000', 'count' => 1 })
  end

  it 'keeps looking for the character of a provisional weapon, but not of a curated one' do
    create(:character, granblue_id: '3040900000')
    banner.rates.pluck(:reward_id).uniq.each do |id|
      create(id.start_with?('2') ? :summon : :weapon, granblue_id: id)
    end
    expect(described_class.call(banner)).to eq('weapons' => [], 'summons' => [], 'characters' => [])

    Weapon.find_by!(granblue_id: '1040000001').update!(provisional: true)
    expect(described_class.call(banner)['characters']).to eq([{ 'next_id' => '3040901000', 'count' => 1 }])
  end
end
