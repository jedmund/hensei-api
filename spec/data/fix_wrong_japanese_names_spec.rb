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

  it "removes Gentiana's page and aura name from Habotan only" do
    page = '<div id="body">蒼紅之舞・竜胆 2040248000.png</div>'
    habotan = create(:summon, granblue_id: '2040341000', name_jp: '蒼紅之舞・竜胆', aura_name_jp: '九王家の威信',
                              wiki_raw_jp: page)
    gentiana = create(:summon, granblue_id: '2040248000', name_jp: '蒼紅之舞・竜胆', aura_name_jp: '九王家の威信',
                               wiki_raw_jp: page)

    migration.up

    expect(Summon.find(habotan.id)).to have_attributes(name_jp: '蒼紅之舞・葉牡丹', aura_name_jp: nil, wiki_raw_jp: nil)
    expect(Summon.find(gentiana.id)).to have_attributes(name_jp: '蒼紅之舞・竜胆', aura_name_jp: '九王家の威信',
                                                        wiki_raw_jp: page)
  end
end
