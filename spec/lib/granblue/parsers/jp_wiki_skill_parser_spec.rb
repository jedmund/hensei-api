# frozen_string_literal: true

require 'rails_helper'

RSpec.describe Granblue::Parsers::JpWikiSkillParser do
  def parse(slug)
    html = Rails.root.join("spec/fixtures/character_skills/character-#{slug}-jpwiki.html").read
    described_class.new(build(:character, wiki_raw_jp: html)).parse
  end

  it 'parses Vikala ougi, abilities (including the transform), and support' do
    result = parse(:vikala)

    aggregate_failures do
      expect(result[:ougi].pluck(:name_jp)).to include('金牙神然')
      expect(result[:abilities].pluck(:name_jp))
        .to include('グリーティング・ドーマウス', 'エンチャンテッド・ドリーム', 'エキセントリックパレード')
      expect(result[:abilities].first)
        .to include(name_jp: 'グリーティング・ドーマウス', unlock_level: nil, enhance_levels: [55], cooldown: 11)
      expect(result[:support].pluck(:name_jp)).to eq(%w[鼠神宮の主 ビート・ザ・マウス])
    end
  end

  it 'parses Caim with four abilities (plus transform) and four support skills' do
    result = parse(:caim)

    aggregate_failures do
      expect(result[:abilities].size).to eq(5)
      expect(result[:abilities].pluck(:name_jp)).to include('ブランクフェイス', 'シークレットハンズ')
      expect(result[:support].size).to eq(4)
    end
  end

  it 'parses Threo form ougi variants and abilities' do
    result = parse(:threo)

    aggregate_failures do
      expect(result[:ougi].size).to eq(6)
      expect(result[:abilities].pluck(:name_jp)).to include('グラウンドゼロ')
      expect(result[:support].size).to eq(3)
    end
  end

  # Newer pages: one table per section, a title row, and no 効果時間 column.
  describe 'the newer page layout' do
    # The skill slots CharacterSkills::JpLocalizer makes: a row with :cooldown starts one.
    def slots(result)
      result[:abilities].each_with_object([]) do |entry, groups|
        groups.empty? || entry.key?(:cooldown) ? groups << [entry[:name_jp]] : groups.last << entry[:name_jp]
      end
    end

    it 'reads the ougi under a title row, one slot per ability, and drops [添付]' do
      result = parse('enyo-summer')

      aggregate_failures do
        expect(result[:ougi].pluck(:name_jp)).to eq(['ケイオス・カーネイジ'])
        expect(slots(result)).to eq([['テロス・ディアコペス'], ['キュドイモス・グラツニア'], ['クリソミリオ']])
        expect(result[:abilities].first).to include(unlock_level: nil, enhance_levels: [55], cooldown: 7)
        expect(result[:support].pluck(:name_jp)).to start_with('魂の蹂躙', '湖畔の戦女神')
      end
    end

    it 'starts a slot for each ability that shares a rowspanned cooldown' do
      result = parse('nectar-water')

      expect(slots(result)).to eq([['犬刀連斬'], ['猿拳轟撃'], ['鳥鋒一閃']])
      expect(result[:abilities].pluck(:cooldown)).to eq([6, 6, 6])
    end

    it 'keeps a transform that inherits its levels through a rowspan in its slot' do
      expect(slots(parse(:zooey)).first).to eq(%w[プリズムグレイス プリズムサンクチュアリ])
    end

    it "keeps a transform that repeats its base's levels in its slot" do
      expect(slots(parse('ewiyar-halloween'))).to eq([%w[魔猫の冥風 魔猫の響冥風], ['一斉攻撃なのじゃ！'], ['『翠』の戯心']])
    end

    it 'reads columns by the header when the table has no +Lv column' do
      result = parse('yuni-holiday')

      expect(slots(result).size).to eq(4)
      expect(result[:abilities].first).to include(cooldown: 1)
    end

    it 'reads an ougi table that has a title row and no header row' do
      expect(parse('seruel-summer')[:ougi].pluck(:name_jp)).to eq(['ロッホ・グレイヴ'])
    end
  end

  describe 'the older page layout' do
    def slots(result)
      result[:abilities].each_with_object([]) do |entry, groups|
        groups.empty? || entry.key?(:cooldown) ? groups << [entry[:name_jp]] : groups.last << entry[:name_jp]
      end
    end

    it 'starts a slot for each link ability under a shared 使用間隔' do
      result = parse('levin-sisters')

      expect(slots(result)).to eq([%w[アクアブレード], %w[ブレイブコンバット], %w[ヒールエボリューション], %w[トライフォース]])
      expect(result[:abilities].pluck(:cooldown)).to eq([3, 3, 3, 9])
    end

    it "keeps an upgraded skill's ++ row in its slot" do
      expect(slots(parse(:veight))[1]).to eq(%w[ノーブルブラッド ノーブルブラッド++])
    end

    it 'keeps a skill whose later row extends its name in its slot' do
      expect(slots(parse(:sara)).map(&:first)).to eq(%w[マエスティティア クアドリガ エメス グラフォス・カルケル])
    end

    it 'reads columns by the header when the table has no +Lv column' do
      result = parse(:yuni)

      expect(slots(result).size).to eq(4)
      expect(result[:abilities].pluck(:cooldown)).to eq([1, 1, 1, 1])
    end
  end

  describe 'mislabeled sections' do
    def parse_rows(*rows)
      body = rows.map { |cells| "<tr>#{cells.map { |cell| cell.start_with?('<td') ? cell : "<td>#{cell}</td>" }.join}</tr>" }.join
      html = "<div id=\"body\"><table class=\"style_table\">#{body}</table></div>"
      described_class.new(build(:character, wiki_raw_jp: html)).parse
    end

    it "reads each stance's charge attacks under a header without a label (Yuisis)" do
      result = parse_rows(['', '名称', '効果'],
                          ['<td rowspan="2">奥義(星薙の型)</td>', '星薙', '効果1'], %w[暁天 効果2],
                          ['<td rowspan="2">奥義(天終の型)</td>', '天終', '効果3'], %w[神薙 効果4])

      expect(result[:ougi].pluck(:name_jp, :effect_jp)).to eq([%w[星薙 効果1], %w[暁天 効果2], %w[天終 効果3], %w[神薙 効果4]])
    end

    it 'reads an アビリティ table without 使用間隔 as support skills (Lancelot)' do
      result = parse_rows(%w[アビリティ 名称 習得Lv 効果], %w[一騎当千 初期 回避率UP])

      expect(result[:support].pluck(:name_jp)).to eq(%w[一騎当千])
      expect(result[:abilities]).to be_empty
    end
  end

  it 'parses Wamdus and skips merged option sub-skills' do
    result = parse(:wamdus)

    aggregate_failures do
      expect(result[:abilities].pluck(:name_jp)).to start_with('スターヴィングドレイン', 'イノセントトキシン')
      expect(result[:abilities].size).to eq(3)
      expect(result[:support].pluck(:name_jp)).to eq(%w[ろーどーのよろこび 理外の『碧』])
    end
  end
end
