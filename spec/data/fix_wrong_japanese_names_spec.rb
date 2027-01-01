# frozen_string_literal: true

require 'rails_helper'
require Rails.root.join('db/data/20270101160001_fix_wrong_japanese_names')

RSpec.describe FixWrongJapaneseNames do
  subject(:migration) { described_class.new }

  before { allow(migration).to receive(:say) }

  it 'corrects names, links and search documents, rerunnably' do
    gawain = create(:character, granblue_id: '3040298000', name_jp: 'Gawain')
    beak = create(:weapon, granblue_id: '1040912400', name_jp: 'イーウィヤピーク', kamigame: nil, gamewith: '218570')

    2.times { migration.up }

    expect(gawain.reload.name_jp).to eq('ガウェイン')
    expect(gawain.pg_search_document.content).to include('ガウェイン')
    expect(beak.reload).to have_attributes(name_jp: 'イーウィヤ・ビーク', kamigame: '武器/SSR/イーウィヤ・ビーク',
                                           gamewith: '302526')
  end

  it 'keeps values an editor has changed' do
    beak = create(:weapon, granblue_id: '1040912400', name_jp: '編集済み', kamigame: 'page/1', gamewith: '1')

    migration.up

    expect(beak.reload).to have_attributes(name_jp: '編集済み', kamigame: 'page/1', gamewith: '1')
  end

  it "replaces Gentiana's page and aura name on Habotan only" do
    page = '<div id="body">蒼紅之舞・竜胆 2040248000.png</div>'
    gentiana = { name_jp: '蒼紅之舞・竜胆', aura_name_jp: '九王家の威信', wiki_raw_jp: page }
    habotan_id = create(:summon, granblue_id: '2040341000', **gentiana).id
    gentiana_id = create(:summon, granblue_id: '2040248000', **gentiana).id

    2.times { migration.up }

    expect(Summon.find(habotan_id)).to have_attributes(name_jp: '蒼紅之舞・葉牡丹', aura_name_jp: '蒼紅之舞・葉牡丹',
                                                       wiki_raw_jp: described_class::HABOTAN_PAGE)
    expect(Summon.find(gentiana_id)).to have_attributes(gentiana)
  end

  it "stores a page the aura build reads Habotan's name and texts from" do
    extractor = Granblue::Extractors::SummonAuraJpExtractor.new
    aura = extractor.extract(described_class::HABOTAN_PAGE)

    expect(aura.name).to eq('蒼紅之舞・葉牡丹')
    described_class::HABOTAN_AURA.each do |uncap_level, text|
      expect(extractor.text(aura, 'main', uncap_level)).to eq(text)
    end
  end
end
