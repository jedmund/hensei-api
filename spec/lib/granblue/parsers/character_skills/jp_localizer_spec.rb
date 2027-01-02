# frozen_string_literal: true

require 'rails_helper'

RSpec.describe Granblue::Parsers::CharacterSkills::JpLocalizer do
  let(:character) { instance_double(Character, wiki_raw_jp: '<html>', style_swap: false, style_name_jp: nil) }
  let(:parsed_pages) { [] }
  let(:jp) do
    {
      abilities: [
        { name_jp: 'ベース', effect_jp: '効果A', cooldown: 8 },
        { name_jp: 'トランス', effect_jp: '効果B' } # transform row — no cooldown, attaches
      ],
      ougi: [{ name_jp: '奥義', effect_jp: '奥義効果' }],
      support: [{ name_jp: 'サポ', effect_jp: 'サポ効果' }]
    }
  end

  before do
    allow(Granblue::Parsers::JpWikiSkillParser).to receive(:new) do |page|
      parsed_pages << page.wiki_raw_jp
      instance_double(Granblue::Parsers::JpWikiSkillParser, parse: jp)
    end
  end

  def version(role, name_jp: nil)
    { attrs: { variant_role: role, name_jp: name_jp, description_jp: nil } }
  end

  it 'aligns JP base and transform text to ability versions by position' do
    slots = [{ attrs: { kind: 'ability', position: 1 }, versions: [version('base'), version('transform_alt')] }]
    described_class.new(character).apply(slots)

    expect(slots[0][:versions][0][:attrs]).to include(name_jp: 'ベース', description_jp: '効果A')
    expect(slots[0][:versions][1][:attrs]).to include(name_jp: 'トランス', description_jp: '効果B')
  end

  it 'does not overwrite an existing name_jp' do
    slots = [{ attrs: { kind: 'ability', position: 1 }, versions: [version('base', name_jp: '既存')] }]
    described_class.new(character).apply(slots)

    expect(slots[0][:versions][0][:attrs][:name_jp]).to eq('既存')
  end

  describe 'support skills' do
    def names(levels, rows)
      jp[:support] = rows.map { |name, level| { name_jp: name, effect_jp: name, unlock_level: level } }
      slots = levels.each_with_index.map do |level, index|
        { attrs: { kind: 'support', position: index + 1 }, versions: [{ attrs: { variant_role: 'base', unlock_level: level } }] }
      end
      described_class.new(character).apply(slots)
      slots.map { |slot| slot[:versions].first[:attrs][:name_jp] }
    end

    it "skips a skill the page doesn't list yet (Katzelia)" do
      expect(names([1, 90, 1, 1], [['亡命', nil], ['審判', nil], ['皇帝', nil]])).to eq(['亡命', nil, '審判', '皇帝'])
    end

    it 'matches by position when the levels do not explain the missing row' do
      expect(names([1, 1, 1], [['一', nil], ['二', nil]])).to eq(['一', '二', nil])
    end

    it 'matches by position when the page lists every skill, whatever its levels' do
      expect(names([1, 95], [['一', nil], ['二', nil]])).to eq(%w[一 二])
    end
  end

  describe 'charge attacks' do
    def names(versions, rows)
      jp[:ougi] = rows.map { |name| { name_jp: name, effect_jp: "#{name}効果" } }
      slot = { attrs: { kind: 'ougi', position: 1 },
               versions: versions.map { |name| { attrs: { variant_role: 'base', name_en: name } } } }
      described_class.new(character).apply([slot])
      slot[:versions].map { |v| v[:attrs][:name_jp] }
    end

    it "gives an upgrade its base's row" do
      expect(names(['Ars Magna', 'Ars Magna ++'], %w[アルス・マグナ])).to eq(%w[アルス・マグナ アルス・マグナ])
    end

    it "keeps the next charge attack's row off an upgrade" do
      expect(names(['Ain Soph Aur', 'Ain Soph Aur ++', 'Paradise Lost'], %w[アイン・ソフ・オウル パラダイス・ロスト]))
        .to eq(%w[アイン・ソフ・オウル アイン・ソフ・オウル パラダイス・ロスト])
    end

    it 'gives an upgrade its own row when the page has one, without the unlock note' do
      expect(names(['All-Out Attack', 'All-Out Attack ++'], %w[総攻撃 総攻撃++(最終上限解放で習得)])).to eq(%w[総攻撃 総攻撃++])
    end

    it 'treats repeated names as one charge attack when the page has a row for each name' do
      expect(names(['Crosscut', 'Crosscut', 'Moonlight Blossoms', 'Moonlight Blossoms'], %w[十文字スラッシュ 雪月桜花(最終上限解放で習得)]))
        .to eq(%w[十文字スラッシュ 十文字スラッシュ 雪月桜花 雪月桜花])
    end

    it 'puts base charge attacks before the ones an uncap teaches' do
      expect(names(%w[Starslayer Heavensbane Sunrise Godslayer],
                   %w[星薙 暁天(最終上限解放で習得) 天終 神薙(最終上限解放で習得)])).to eq(%w[星薙 天終 暁天 神薙])
    end

    it "leaves a charge attack the page doesn't list blank" do
      expect(names(%w[Lebensstrahl Lied], %w[レーベン・シュトラール])).to eq(['レーベン・シュトラール', nil])
    end
  end

  describe 'a page that lists the transforms after every base ability' do
    let(:jp) do
      names = %w[一 二 三 一改 三改]
      { abilities: names.map { |name| { name_jp: name, effect_jp: name, cooldown: 5 } }, ougi: [], support: [] }
    end

    def slot(position, *roles)
      { attrs: { kind: 'ability', position: position }, versions: roles.map { |role| version(role) } }
    end

    def names(slots)
      slots.map { |s| s[:versions].map { |v| v[:attrs][:name_jp] } }
    end

    it "gives each slot with a transform the next trailing row, in the slots' order" do
      slots = [slot(1, 'base', 'form_alt'), slot(2, 'base'), slot(3, 'base', 'transform_alt')]
      described_class.new(character).apply(slots)

      expect(names(slots)).to eq([%w[一 一改], %w[二], %w[三 三改]])
    end

    it "leaves the trailing rows alone when they don't match the transforms one to one" do
      slots = [slot(1, 'base', 'form_alt'), slot(2, 'base'), slot(3, 'base')]
      described_class.new(character).apply(slots)

      expect(names(slots)).to eq([%w[一 一], %w[二], %w[三]])
    end
  end

  describe 'a page shared by a base character and its style shift' do
    let(:page) do
      '<div id="body"><h3>基本情報</h3><div>BASE</div>' \
        '<h3>スタイルシフト「スーパーシンダラ」</h3><div>STYLE</div>' \
        '<h3>プロフィール</h3><div>PROFILE</div></div>'
    end
    let(:slots) { [{ attrs: { kind: 'ability', position: 1 }, versions: [version('base')] }] }

    it 'reads the page without the style section for the base row' do
      base = instance_double(Character, wiki_raw_jp: page, style_swap: false, style_name_jp: nil)
      described_class.new(base).apply(slots)

      aggregate_failures do
        expect(parsed_pages.sole).to include('BASE', 'PROFILE')
        expect(parsed_pages.sole).not_to include('STYLE')
      end
    end

    it "reads only the style's own section for the style row" do
      style = instance_double(Character, wiki_raw_jp: page, style_swap: true, style_name_jp: 'スーパーシンダラ')
      described_class.new(style).apply(slots)

      aggregate_failures do
        expect(parsed_pages.sole).to include('STYLE')
        expect(parsed_pages.sole).not_to include('BASE')
        expect(parsed_pages.sole).not_to include('PROFILE')
      end
    end

    it 'leaves a style row without JP text when the page has no style section' do
      style = instance_double(Character, wiki_raw_jp: page.sub('スタイルシフト「スーパーシンダラ」', '別ページ'),
                                         style_swap: true, style_name_jp: 'スーパーシンダラ')
      described_class.new(style).apply(slots)

      aggregate_failures do
        expect(parsed_pages).to be_empty
        expect(slots[0][:versions][0][:attrs][:name_jp]).to be_nil
      end
    end
  end

  it 'is a no-op when wiki_raw_jp is blank' do
    blank = instance_double(Character, wiki_raw_jp: '')
    slots = [{ attrs: { kind: 'ability', position: 1 }, versions: [version('base')] }]
    described_class.new(blank).apply(slots)

    expect(slots[0][:versions][0][:attrs][:name_jp]).to be_nil
  end
end
