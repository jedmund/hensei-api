# frozen_string_literal: true

require 'rails_helper'

RSpec.describe Granblue::KamigamePath do
  let(:root) { 'https://kamigame.jp/%E3%82%B0%E3%83%A9%E3%83%96%E3%83%AB' }

  describe '.normalize' do
    it 'takes the path out of a pasted URL, encoded or not' do
      encoded = "#{root}/%E3%82%AD%E3%83%A3%E3%83%A9%E3%82%AF%E3%82%BF%E3%83%BC/SSR%E3%83%8D%E3%83%8F%E3%83%B3.html"
      expect(described_class.normalize(encoded)).to eq('キャラクター/SSRネハン')
      expect(described_class.normalize(" #{root}/page/455039737711842824.html?a=1#b ")).to eq('page/455039737711842824')
      expect(described_class.normalize('https://kamigame.jp/グラブル/武器/SSR/リンネ.html')).to eq('武器/SSR/リンネ')
    end

    it 'leaves a stored path, a blank and nil as they are' do
      expect(described_class.normalize('召喚石/SSR/アグニス')).to eq('召喚石/SSR/アグニス')
      expect(described_class.normalize('')).to eq('')
      expect(described_class.normalize(nil)).to be_nil
    end

    it 'reads a bare page ID' do
      expect(described_class.normalize('455039737711842824')).to eq('page/455039737711842824')
      expect(described_class.from_wiki('455039737711842824', :character, rarity: 3)).to eq('page/455039737711842824')
    end

    it 'keeps a value it cannot decode' do
      expect(described_class.normalize('page/%E3%82')).to eq('page/%E3%82')
    end
  end

  describe '.from_wiki' do
    it 'reads a URL' do
      expect(described_class.from_wiki("#{root}/page/455039737711842824.html", :weapon)).to eq('page/455039737711842824')
    end

    it 'puts older names in their folder' do
      expect(described_class.from_wiki('SSR/シンダラ', :character)).to eq('キャラクター/SSRシンダラ')
      expect(described_class.from_wiki('SSRオロロジャイア', :character)).to eq('キャラクター/SSRオロロジャイア')
      expect(described_class.from_wiki('SSR/アグニス', :summon)).to eq('召喚石/SSR/アグニス')
      expect(described_class.from_wiki('リンネ', :weapon, rarity: 3)).to eq('武器/SSR/リンネ')
      expect(described_class.from_wiki('SRリンネ', :weapon, rarity: 2)).to eq('武器/SR/リンネ')
    end

    it 'reads the value in leftover template text' do
      expect(described_class.from_wiki('{{{link_kamigame|ファウスト}}}', :weapon, rarity: 3)).to eq('武器/SSR/ファウスト')
      expect(described_class.from_wiki('{{{link_kamigame|{{{jpname|}}}}}}', :weapon, rarity: 3)).to be_nil
    end

    it 'gives nothing when the page is unclear' do
      # Could be any version of the character
      expect(described_class.from_wiki('ヨウ', :character, rarity: 3)).to be_nil
      expect(described_class.from_wiki('リンネ', :weapon)).to be_nil
      expect(described_class.from_wiki(nil, :summon)).to be_nil
    end
  end

  it 'normalizes the attribute on every model that stores one' do
    url = "#{root}/page/455039737711842824.html"
    [Character, Weapon, Summon, Event].each do |model|
      expect(model.new(kamigame: url).kamigame).to eq('page/455039737711842824')
    end
  end
end
