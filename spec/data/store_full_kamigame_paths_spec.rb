# frozen_string_literal: true

require 'rails_helper'
require Rails.root.join('db/data/20270101100001_store_full_kamigame_paths')

RSpec.describe StoreFullKamigamePaths do
  subject(:migration) { described_class.new }

  before { allow(migration).to receive(:say) }

  # update_column skips the model's normalization, leaving the values as production has them
  def item(factory, granblue_id, kamigame, **attrs)
    create(factory, granblue_id: granblue_id, **attrs).tap { |row| row.update_column(:kamigame, kamigame) }
  end

  it 'maps checked values to their pages, by version, and is rerunnable' do
    # Two characters named You: the bare name means the newer one
    old = item(:character, '3040393000', 'SSR/ヨウ')
    summer = item(:character, '3040671000', 'ヨウ')
    summon = item(:summon, '2040462000', 'SSRバステト')
    gone = item(:weapon, '1040029900', 'SSR遺都の継ぎ刃')

    2.times { migration.up }

    expect(old.reload.kamigame).to eq('キャラクター/SSRヨウ')
    expect(summer.reload.kamigame).to eq('page/433568277176807380')
    expect(summon.reload.kamigame).to eq('page/438065769545251298')
    expect(gone.reload.kamigame).to be_nil
  end

  it 'links weapons and summons that had no link, leaving links added since' do
    weapon = item(:weapon, '1040818000', nil)
    summon = item(:summon, '2040335000', '')
    linked = item(:summon, '2040411000', 'page/1')

    migration.up

    expect(weapon.reload.kamigame).to eq('page/402450079325150342')
    expect(summon.reload.kamigame).to eq('召喚石/SSR/水着サテュロス')
    expect(linked.reload.kamigame).to eq('page/1')
  end

  it 'converts values that were not checked by their format' do
    edited = item(:character, '3040671000', 'SSR/水着ヨウ')
    added = item(:weapon, '1049999900', '新しい剣', rarity: 3)
    bare_id = item(:character, '3040693000', '455039737711842824')
    blank = item(:summon, '2049999000', nil)

    migration.up

    expect(edited.reload.kamigame).to eq('キャラクター/SSR水着ヨウ')
    expect(added.reload.kamigame).to eq('武器/SSR/新しい剣')
    expect(bare_id.reload.kamigame).to eq('page/455039737711842824')
    expect(blank.reload.kamigame).to be_nil
  end

  it 'drops the イベント/ folder from Exo Crucible paths' do
    event = create(:event, kamigame: 'イベント/神滅戦/エクスディアボロス_index')
    other = create(:event, kamigame: 'イベント/天上劇団もぐら座/index')

    migration.up

    expect(event.reload.kamigame).to eq('神滅戦/エクスディアボロス_index')
    expect(other.reload.kamigame).to eq('イベント/天上劇団もぐら座/index')
  end

  it 'only maps to full paths' do
    targets = JSON.parse(Rails.root.join('data/kamigame_paths.json').read).values.flatten.pluck('to').compact

    expect(targets).to all(match(%r{\A(キャラクター/(SSR|SR|R)|(武器|召喚石)/(SSR|SR|R)/|page/\d+\z)}))
  end
end
