# frozen_string_literal: true

require 'rails_helper'
require Rails.root.join('db/data/20270101110001_fill_missing_gamewith_links')

RSpec.describe FillMissingGamewithLinks do
  subject(:migration) { described_class.new }

  before { allow(migration).to receive(:say) }

  it 'fills empty links and keeps the ones already set, rerunnably' do
    empty = create(:character, granblue_id: '3040685000', gamewith: nil)
    blank = create(:summon, granblue_id: '2040335000', gamewith: '')
    set = create(:character, granblue_id: '3040686000', gamewith: '1')

    2.times { migration.up }

    expect(empty.reload.gamewith).to eq('587845')
    expect(blank.reload.gamewith).to eq('160449')
    expect(set.reload.gamewith).to eq('1')
  end

  it 'takes the ID out of malformed values' do
    wrapped = create(:weapon, granblue_id: '1049999900', gamewith: '{{{link_gamewith|63681}}}')
    nothing = create(:weapon, granblue_id: '1049999800', gamewith: '{{{link_gamewith|}}}')

    null = create(:weapon, granblue_id: '1040712700', gamewith: 'NULL')

    migration.up

    expect(wrapped.reload.gamewith).to eq('63681')
    expect(nothing.reload.gamewith).to be_nil
    expect(null.reload.gamewith).to eq('414900')
  end

  it 'only holds article IDs' do
    ids = JSON.parse(Rails.root.join('data/gamewith_ids.json').read).values.flat_map(&:values)

    expect(ids).to all(match(/\A\d+\z/))
  end
end
