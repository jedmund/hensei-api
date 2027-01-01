# frozen_string_literal: true

require 'rails_helper'

RSpec.describe 'FixCharacterWikiPages' do
  let(:migration_class) do
    require Rails.root.join('db/data/20261122130000_fix_character_wiki_pages') unless defined?(FixCharacterWikiPages)
    FixCharacterWikiPages
  end

  def character(granblue_id, wiki_en: 'Page', wiki_ja: nil, en_page: nil, jp_page: nil)
    Character.without_skill_build do
      record = Character.find_by(granblue_id: granblue_id) || create(:character, granblue_id: granblue_id)
      record.update_columns(wiki_en: wiki_en, wiki_ja: wiki_ja)
      record.update!(wiki_raw: en_page) if en_page
      record.update!(wiki_raw_jp: jp_page) if jp_page
      record
    end
  end

  def page(owner, kind)
    Source.find_by(owner_type: 'Character', owner_id: owner.id, kind: kind)&.body
  end

  def en(id) = "{{Character\n|id=#{id}\n|name=X\n}}"
  def jp(id) = %(<img src="#{id}_01.jpg"><img src="#{id}_02.jpg">)

  def run
    migration_class.new.tap { |m| m.verbose = false }.up
  end

  it "points a version at its own Japanese page and removes the other character's" do
    ewiyar = character('3040680000', wiki_ja: 'イーウィヤ (SSR)', jp_page: jp('3040378000'))

    run

    expect(ewiyar.reload.wiki_ja).to eq('イーウィヤ (SSR)ハロウィンバージョン')
    expect(page(ewiyar, 'wiki_raw_jp')).to be_nil
  end

  it 'gives a character with its own page but no title that page' do
    yaia = character('3040458000', jp_page: jp('3040458000'))

    run

    expect(yaia.reload.wiki_ja).to eq('ヤイア (SSR)')
    expect(page(yaia, 'wiki_raw_jp')).to eq(jp('3040458000'))
  end

  it "swaps Stan's English and Japanese pages and titles" do
    r = character('3020019000', wiki_en: 'Stan (Event)', wiki_ja: 'スタン (SR)', en_page: en('3030129000'), jp_page: jp('3030129000'))
    sr = character('3030129000', wiki_en: 'Stan', wiki_ja: 'スタン (R)', en_page: en('3020019000'), jp_page: jp('3020019000'))

    run

    expect([r.reload.wiki_en, r.wiki_ja]).to eq(['Stan', 'スタン (R)'])
    expect([sr.reload.wiki_en, sr.wiki_ja]).to eq(['Stan (Event)', 'スタン (SR)'])
    expect(page(r, 'wiki_raw')).to eq(en('3020019000'))
    expect(page(sr, 'wiki_raw')).to eq(en('3030129000'))
    expect(page(r, 'wiki_raw_jp')).to eq(jp('3020019000'))
    expect(page(sr, 'wiki_raw_jp')).to eq(jp('3030129000'))
  end

  it "removes an English page that names another character and keeps pages that are the character's own" do
    olivia = character('3040145000', wiki_en: 'Olivia', en_page: en('3040508000'))
    randall = character('3040682000', wiki_ja: 'ランドル (SSR)ハロウィンバージョン', jp_page: jp('3040682000'))

    run

    expect(olivia.reload.wiki_en).to eq('Olivia (Grand)')
    expect(page(olivia, 'wiki_raw')).to be_nil
    expect(page(randall, 'wiki_raw_jp')).to eq(jp('3040682000'))
  end

  it "renames the icon snapshot's entries that carry the old page's names" do
    entry = ->(name, icon) { { granblue_id: '3040145000', style: 1, kind: 'ability', position: 3, ordinal: 1, name_en: name, game_icon: icon } }
    other = { granblue_id: '3040508000', style: 1, kind: 'ability', position: 3, ordinal: 1, name_en: 'And Ever', game_icon: '2259_3' }
    body = ->(*entries) { "[\n#{entries.map { |e| "  #{JSON.generate(e)}" }.join(",\n")}\n]\n" }
    Source.put(nil, :icon_snapshot, body.call(entry.call('And Ever', '532_3'), other), key: 'character_skills')

    run

    stored = Source.find_by(kind: 'icon_snapshot', key: 'character_skills')
    expect(stored.body).to eq(body.call(entry.call('Nevermore', '532_3'), other))
    expect(stored.sha256).to eq(Digest::SHA256.hexdigest(stored.body))
  end

  it 'leaves unlisted characters alone' do
    other = character('3040378000', wiki_en: 'Ewiyar', wiki_ja: 'イーウィヤ (SSR)', en_page: en('3040680000'), jp_page: jp('3040680000'))

    run

    expect([other.reload.wiki_en, other.wiki_ja]).to eq(['Ewiyar', 'イーウィヤ (SSR)'])
    expect(page(other, 'wiki_raw')).to be_present
    expect(page(other, 'wiki_raw_jp')).to be_present
  end

  it 'changes nothing on a second run' do
    character('3020019000', wiki_en: 'Stan (Event)', wiki_ja: 'スタン (SR)', en_page: en('3030129000'), jp_page: jp('3030129000'))
    character('3030129000', wiki_en: 'Stan', wiki_ja: 'スタン (R)', en_page: en('3020019000'), jp_page: jp('3020019000'))
    run
    migration = migration_class.new.tap { |m| m.verbose = false }
    allow(migration).to receive(:say)
    migration.up
    expect(migration).to have_received(:say).with('characters.wiki_en: 0 retitled; English pages: 0 removed, 0 moved')
    expect(migration).to have_received(:say).with('characters.wiki_ja: 0 retitled; Japanese pages: 0 removed, 0 moved')
    expect(migration).to have_received(:say).with('icon snapshot: 0 entries renamed')
  end
end
