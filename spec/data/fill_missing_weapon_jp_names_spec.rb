# frozen_string_literal: true

require 'rails_helper'
require Rails.root.join('db/data/20270102100001_fill_missing_weapon_jp_names')

RSpec.describe FillMissingWeaponJpNames do
  subject(:migration) { described_class.new }

  before { allow(migration).to receive(:say) }

  it 'fills blank names and links and refreshes search, and keeps what an editor set' do
    rapier = create(:weapon, granblue_id: '1020000400', name_jp: nil, kamigame: nil)
    flag = create(:weapon, granblue_id: '1030005900', name_jp: '編集済み', kamigame: 'page/1')

    2.times { migration.up }

    expect(rapier.reload).to have_attributes(name_jp: 'サンダーレイピア', kamigame: '武器/R/サンダーレイピア')
    expect(rapier.pg_search_document.content).to include('サンダーレイピア')
    expect(flag.reload).to have_attributes(name_jp: '編集済み', kamigame: 'page/1')
  end
end
