# frozen_string_literal: true

require 'rails_helper'
require Rails.root.join('db/data/20270101140001_link_weapons_to_jp_wiki_lists')

RSpec.describe LinkWeaponsToJpWikiLists do
  subject(:migration) { described_class.new }

  before { allow(migration).to receive(:say) }

  it 'links blank rows to their set or list page, rerunnably' do
    vintage = create(:weapon, granblue_id: '1040000100', wiki_ja: nil)
    rare = create(:weapon, granblue_id: '1030000000', wiki_ja: '')
    summon = create(:summon, granblue_id: '2020017000', wiki_ja: nil)

    2.times { migration.up }

    expect(vintage.reload.wiki_ja).to eq('武器概要/ヴィンテージシリーズ')
    expect(rare.reload.wiki_ja).to eq('武器SR')
    expect(summon.reload.wiki_ja).to eq('召喚石R')
  end

  it 'corrects a wrong title only while it is unchanged' do
    wrong = create(:weapon, granblue_id: '1040902500', wiki_ja: '武器/玄武甲槌 (SSR)')
    edited = create(:weapon, granblue_id: '1040217600', wiki_ja: '武器/編集済み (SSR)')

    migration.up

    expect(wrong.reload.wiki_ja).to eq('武器/朱雀光剣 (SSR)')
    expect(edited.reload.wiki_ja).to eq('武器/編集済み (SSR)')
  end
end
