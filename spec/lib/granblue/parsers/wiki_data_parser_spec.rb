# frozen_string_literal: true

require 'rails_helper'

RSpec.describe Granblue::Parsers::WikiDataParser do
  describe '.parse_wiki_text' do
    it 'extracts key-value pairs from wiki markup' do
      text = "|name = Katalina\n|element = Water\n|rarity = SSR"
      result = described_class.parse_wiki_text(text)

      aggregate_failures do
        expect(result['name']).to eq('Katalina')
        expect(result['element']).to eq('Water')
        expect(result['rarity']).to eq('SSR')
      end
    end

    it 'stops at Gameplay Notes section' do
      text = "|name = Katalina\n== Gameplay Notes ==\n|hidden = secret"
      result = described_class.parse_wiki_text(text)
      expect(result).to have_key('name')
      expect(result).not_to have_key('hidden')
    end

    it 'skips non-pipe lines' do
      text = "Some text\n|name = Katalina\nMore text"
      result = described_class.parse_wiki_text(text)
      expect(result.keys).to eq(['name'])
    end

    it 'skips blank values' do
      text = "|name = Katalina\n|element ="
      result = described_class.parse_wiki_text(text)
      expect(result).not_to have_key('element')
    end

    it 'handles values with equals signs' do
      text = '|link = http://example.com?a=1&b=2'
      result = described_class.parse_wiki_text(text)
      expect(result['link']).to eq('http://example.com?a=1&b=2')
    end
  end

  describe '.parse_date' do
    it 'parses valid date strings' do
      expect(described_class.parse_date('2024-03-15')).to eq(Date.new(2024, 3, 15))
    end

    it 'returns nil for invalid dates' do
      expect(described_class.parse_date('not-a-date')).to be_nil
    end

    it 'returns nil for nil input' do
      expect(described_class.parse_date(nil)).to be_nil
    end
  end

  describe '.parse_gamewith_url' do
    it 'extracts ID from full URL' do
      url = 'https://xn--bck3aza1a2if6kra4ee0hf.gamewith.jp/article/show/519325'
      expect(described_class.parse_gamewith_url(url)).to eq('519325')
    end

    it 'returns direct numeric ID' do
      expect(described_class.parse_gamewith_url('519325')).to eq('519325')
    end

    it 'extracts from template syntax' do
      expect(described_class.parse_gamewith_url('{{{link_gamewith|519325}}}')).to eq('519325')
    end

    it 'returns nil for blank input' do
      expect(described_class.parse_gamewith_url('')).to be_nil
    end

    it 'returns nil for non-matching input' do
      expect(described_class.parse_gamewith_url('random text')).to be_nil
    end
  end

  describe '.character_season_from_series' do
    it 'returns season for seasonal series' do
      aggregate_failures do
        expect(described_class.character_season_from_series('valentine', '')).to eq(1)
        expect(described_class.character_season_from_series('summer', '')).to eq(3)
        expect(described_class.character_season_from_series('halloween', '')).to eq(4)
        expect(described_class.character_season_from_series('holiday', '')).to eq(5)
        expect(described_class.character_season_from_series('formal', '')).to eq(2)
      end
    end

    it 'falls back to obtain field' do
      expect(described_class.character_season_from_series('', 'premium,summer')).to eq(3)
    end

    it 'returns nil for non-seasonal' do
      expect(described_class.character_season_from_series('grand', 'premium')).to be_nil
    end
  end

  describe '.rarity_from' do
    it 'reads the wiki rarity regardless of case' do
      expect(described_class.rarity_from('sr', '1030000100')).to eq(2)
      expect(described_class.rarity_from(' SSR ', '1040000100')).to eq(3)
      expect(described_class.rarity_from('r', '1020000100')).to eq(1)
    end

    it 'falls back to the rarity digit in the granblue id' do
      expect(described_class.rarity_from(nil, '1030004400')).to eq(2)
      expect(described_class.rarity_from('', '2020028000')).to eq(1)
      expect(described_class.rarity_from(nil, '3040054000')).to eq(3)
      expect(described_class.rarity_from(nil, nil)).to be_nil
    end
  end

  describe '.parse_weapon rarity and max level' do
    it 'parses a lowercase SR weapon as SR with an SR max level' do
      result = described_class.parse_weapon("|id=1030605500\n|rarity=sr\n|evo_base=3\n|evo_max=3")
      expect(result).to include(rarity: 2, max_level: 75)
    end

    it 'parses an R weapon as R' do
      result = described_class.parse_weapon("|id=1020102100\n|rarity=r\n|evo_max=3")
      expect(result).to include(rarity: 1, max_level: 50)
    end
  end

  describe '.parse_summon rarity and max level' do
    it 'parses a lowercase SR summon as SR with an SR max level' do
      result = described_class.parse_summon("|id=2030009000\n|rarity=sr")
      expect(result).to include(rarity: 2, max_level: 75)
    end
  end

  describe '.calculate_weapon_max_level' do
    it 'returns 50 for R weapons' do
      expect(described_class.calculate_weapon_max_level(1, false, false, false)).to eq(50)
    end

    it 'returns 75 for SR weapons' do
      expect(described_class.calculate_weapon_max_level(2, false, false, false)).to eq(75)
    end

    it 'returns 120 for FLB SR weapons' do
      expect(described_class.calculate_weapon_max_level(2, true, false, false)).to eq(120)
    end

    it 'returns nil when the rarity is unknown' do
      expect(described_class.calculate_weapon_max_level(nil, false, false, false)).to be_nil
    end

    it 'returns 100 for base SSR weapons' do
      expect(described_class.calculate_weapon_max_level(3, false, false, false)).to eq(100)
    end

    it 'returns 150 for FLB SSR weapons' do
      expect(described_class.calculate_weapon_max_level(3, true, false, false)).to eq(150)
    end

    it 'returns 200 for ULB SSR weapons' do
      expect(described_class.calculate_weapon_max_level(3, true, true, false)).to eq(200)
    end

    it 'returns 250 for transcendence SSR weapons' do
      expect(described_class.calculate_weapon_max_level(3, true, true, true)).to eq(250)
    end
  end

  describe '.calculate_summon_max_level' do
    it 'returns 50 for R summons' do
      expect(described_class.calculate_summon_max_level(1, false, false, false)).to eq(50)
    end

    it 'returns 75 for SR summons' do
      expect(described_class.calculate_summon_max_level(2, false, false, false)).to eq(75)
    end

    it 'returns nil when the rarity is unknown' do
      expect(described_class.calculate_summon_max_level(nil, false, false, false)).to be_nil
    end

    it 'returns 100 for base SSR summons' do
      expect(described_class.calculate_summon_max_level(3, false, false, false)).to eq(100)
    end

    it 'returns 250 for transcendence SSR summons' do
      expect(described_class.calculate_summon_max_level(3, true, true, true)).to eq(250)
    end
  end

  describe '.find_weapon_series_by_name' do
    it 'converts name to slug and queries WeaponSeries' do
      series = instance_double(WeaponSeries, id: 42)
      allow(WeaponSeries).to receive(:find_by).with(slug: 'revenant').and_return(series)

      result = described_class.find_weapon_series_by_name('Revenant Weapons')
      expect(result).to eq(series)
    end

    it 'strips trailing Weapons/Series from name' do
      allow(WeaponSeries).to receive(:find_by).with(slug: 'revenant').and_return(nil)
      described_class.find_weapon_series_by_name('Revenant Weapons')
      expect(WeaponSeries).to have_received(:find_by).with(slug: 'revenant')
    end

    it 'returns nil for blank name' do
      expect(described_class.find_weapon_series_by_name('')).to be_nil
    end
  end

  describe '.parse_character' do
    it 'returns empty hash for blank input' do
      expect(described_class.parse_character('')).to eq({})
    end

    it 'parses character wiki text' do
      wiki_text = <<~WIKI
        |name = Katalina
        |jpname = カタリナ
        |id = 3040001000
        |element = Water
        |rarity = SSR
        |max_evo = 5
      WIKI

      result = described_class.parse_character(wiki_text)

      aggregate_failures do
        expect(result[:name_en]).to eq('Katalina')
        expect(result[:name_jp]).to eq('カタリナ')
        expect(result[:granblue_id]).to eq('3040001000')
        expect(result[:element]).to eq(Granblue::Parsers::Wiki.elements['Water'])
        expect(result[:rarity]).to eq(Granblue::Parsers::Wiki.rarities['SSR'])
        expect(result[:flb]).to be true
        expect(result[:transcendence]).to be false
      end
    end

    it 'classifies the story uncap type as three base stars followed by FLB and ULB' do
      wiki_text = <<~WIKI
        |name = Katalina
        |rarity = SR
        |uncap_type = story
        |max_evo = 5
        |5star_date = 2019-08-22
      WIKI

      result = described_class.parse_character(wiki_text)

      aggregate_failures do
        expect(result[:flb]).to be true
        expect(result[:special]).to be true
        expect(result[:ulb]).to be true
        expect(result[:transcendence]).to be false
        expect(result[:ulb_date]).to eq(Date.new(2019, 8, 22))
        expect(result).not_to have_key(:flb_date)
        expect(result).not_to have_key(:transcendence_date)
      end
    end

    it 'accepts the legacy six-star date shape for a story ULB character' do
      wiki_text = <<~WIKI
        |name = Katalina
        |rarity = SR
        |uncap_type = story
        |max_evo = 6
        |5star_date = 2019-08-22
        |6star_date = 2026-08-01
      WIKI

      result = described_class.parse_character(wiki_text)

      aggregate_failures do
        expect(result[:special]).to be true
        expect(result[:ulb]).to be true
        expect(result[:transcendence]).to be false
        expect(result[:flb_date]).to eq(Date.new(2019, 8, 22))
        expect(result[:ulb_date]).to eq(Date.new(2026, 8, 1))
        expect(result).not_to have_key(:transcendence_date)
      end
    end

    it 'keeps an SSR max_evo 6 character on the transcendence progression' do
      wiki_text = <<~WIKI
        |name = Threo
        |rarity = SSR
        |max_evo = 6
        |6star_date = 2020-12-21
      WIKI

      result = described_class.parse_character(wiki_text)

      aggregate_failures do
        expect(result[:special]).to be false
        expect(result[:ulb]).to be false
        expect(result[:transcendence]).to be true
        expect(result[:transcendence_date]).to eq(Date.new(2020, 12, 21))
        expect(result).not_to have_key(:ulb_date)
      end
    end
  end

  describe '.parse_weapon' do
    it 'returns empty hash for blank input' do
      expect(described_class.parse_weapon('')).to eq({})
    end

    it 'strips _note suffix from granblue_id' do
      wiki_text = "|id = 1040007100_note\n|name = Sword"
      result = described_class.parse_weapon(wiki_text)
      expect(result[:granblue_id]).to eq('1040007100')
    end

    it 'parses weapon uncap status' do
      wiki_text = "|name = Sword\n|rarity = ssr\n|evo_max = 6"
      result = described_class.parse_weapon(wiki_text)

      aggregate_failures do
        expect(result[:flb]).to be true
        expect(result[:ulb]).to be true
        expect(result[:transcendence]).to be true
        expect(result[:max_level]).to eq(250)
      end
    end
  end

  describe '.parse_summon' do
    it 'returns empty hash for blank input' do
      expect(described_class.parse_summon('')).to eq({})
    end

    it 'parses summon wiki text' do
      wiki_text = <<~WIKI
        |name = Bahamut
        |jpname = バハムート
        |id = 2040003000
        |element = Dark
        |rarity = SSR
        |max_evo = 5
      WIKI

      result = described_class.parse_summon(wiki_text)

      aggregate_failures do
        expect(result[:name_en]).to eq('Bahamut')
        expect(result[:name_jp]).to eq('バハムート')
        expect(result[:granblue_id]).to eq('2040003000')
        expect(result[:flb]).to be true
        expect(result[:ulb]).to be true
      end
    end
  end
end
