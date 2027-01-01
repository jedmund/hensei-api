# frozen_string_literal: true

require 'rails_helper'
require Rails.root.join('db/data/20270101130001_finish_character_links')

RSpec.describe FinishCharacterLinks do
  subject(:migration) { described_class.new }

  before { allow(migration).to receive(:say) }

  it 'fills blank Kamigame links and keeps the ones already set' do
    blank = create(:character, granblue_id: '3040485000', kamigame: nil)
    set = create(:character, granblue_id: '3040537000', kamigame: 'page/123456789012345678')

    2.times { migration.up }

    expect(blank.reload.kamigame).to eq('キャラクター/SSR光ジークフリート')
    expect(set.reload.kamigame).to eq('page/123456789012345678')
  end

  it "gives Malinda's attack form its own page" do
    attack = create(:character, granblue_id: '3030093000-1', kamigame: 'キャラクター/SRベス（バランス）')

    migration.up

    expect(attack.reload.kamigame).to eq('キャラクター/SRベス（攻撃）')
  end

  it "replaces the SSR version's GameWith article only where it is still set" do
    cassius = create(:character, granblue_id: '3030262000', gamewith: '262194')
    friday = create(:character, granblue_id: '3030271000', gamewith: '999999')

    migration.up

    expect(cassius.reload.gamewith).to eq('136522')
    expect(friday.reload.gamewith).to eq('999999')
  end

  it 'gives Lagrange and Lagrange Mk II their own names, link and search documents, rerunnably' do
    base = create(:weapon, granblue_id: '1040617900', name_jp: 'ラグランジュ・リビルド', gamewith: nil)
    mk2 = create(:weapon, granblue_id: '1040618000', name_jp: 'ラグランジュ', gamewith: '423931')

    2.times { migration.up }

    expect(base.reload).to have_attributes(name_jp: 'ラグランジュ', gamewith: '423931')
    expect(mk2.reload).to have_attributes(name_jp: 'ラグランジュ・リビルド', gamewith: nil)
    expect(mk2.pg_search_document.content).to include('ラグランジュ・リビルド')
    expect(base.pg_search_document.content).not_to include('リビルド')
  end
end
