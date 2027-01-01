# frozen_string_literal: true

# Points each listed character at its own wiki pages (GBF-285). These characters were reading
# another character's page, so their skills came from someone else: Halloween Ewiyar showed
# the base Ewiyar's Japanese skills, and Stan's R and SR rows had each other's.
#
# Japanese (wiki_ja, gbf-wiki.com):
#   - most are alternate versions whose gbf.wiki page has no Japanese link, so the downloader
#     built the title from name_jp and rarity and landed on the base character's page;
#   - gbf.wiki's own link is wrong for a few (Cassius and Friday SR link the SSR page,
#     Lancelot (Wind) links the SR event page, Medusa (Grand) reaches Shushuku's);
#   - Randall (Halloween) had the right title but a stored copy of Azusa's page;
#   - Eugen (SSR), Ayer (Fire) and Farrah (SSR) had no page fetched yet, and would have
#     fetched the base character's.
#   Each title was checked on 2026-11-22: the page names the character's game id more than
#   any other id.
#
# English (wiki_en, gbf.wiki): the titles are the gbf.wiki Cargo characters table's page for
# each id (queried 2026-11-22). Mary (Summer) keeps its title; its stored page was another
# character's.
#
# The lists come from a production backup of 2026-11-22: every character whose stored page
# doesn't belong to it. 36 characters with their own page stored but no title were added on
# 2027-01-01, so they link to it.
#
# Stored pages: a listed character's page is wrong when it names another character (English:
# the page's |id=; Japanese: the page doesn't mention the character's id). Wrong pages are
# removed, and one that belongs to another listed character left without a page moves there
# (Stan's pages are swapped this way). The rest have to be fetched again; characters without
# a page keep their current skills until then:
#   bin/rails granblue:fetch_wiki_data ids=<ENGLISH ids>
#   bin/rails granblue:download_jp_wiki missing=true
# then rebuild the listed characters (bin/rails granblue:build_character_skills mode=write ids=…).
#
# Rerunnable: titles are written only when they differ, and pages that belong to their
# character are never touched.
class FixCharacterWikiPages < ActiveRecord::Migration[8.1]
  class StoredSource < ApplicationRecord
    self.table_name = 'sources'
  end

  JAPANESE = {
    '3020019000' => 'スタン (R)',
    '3030129000' => 'スタン (SR)',
    '3030262000' => 'カシウス (SR)',
    '3030271000' => 'フライデー (SR)',
    '3040140000' => 'ランスロット (SSR)風属性バージョン',
    '3040434000' => 'エウロペ (SSR)クリスマスバージョン',
    '3040456000' => 'イルザ (SSR)浴衣バージョン',
    '3040463000' => 'リリィ (SSR)風属性バージョン',
    '3040465000' => 'コルワ (SSR)水属性バージョン',
    '3040466000' => 'バアル (SSR)火属性バージョン',
    '3040469000' => 'フォリア (SSR)浴衣バージョン',
    '3040470000' => 'エニュオ (SSR)水着バージョン',
    '3040471000' => 'バザラガ (SSR)水着バージョン',
    '3040472000' => 'フェディエル (SSR)水着バージョン',
    '3040473000' => 'ユリウス (SSR)水着バージョン',
    '3040474000' => 'アリーザ (SSR)水着バージョン',
    '3040475000' => 'サーヴァンツ ドロシー＆クラウディア (SSR)水着バージョン',
    '3040479000' => 'アニラ (SSR)浴衣バージョン',
    '3040480000' => 'セルエル (SSR)水着バージョン',
    '3040495000' => 'ユニ (SSR)クリスマスバージョン',
    '3040496000' => 'イルノート (SSR)クリスマスバージョン',
    '3040497000' => 'ヘレル・ベン・シャレム (SSR)クリスマスバージョン',
    '3040498000' => 'ノア (SSR)クリスマスバージョン',
    '3040508000' => 'オリヴィエ (SSR)土属性バージョン',
    '3040512000' => 'シンダラ (SSR)バレンタインバージョン',
    '3040515000' => 'サンダルフォン (SSR)光属性リミテッドバージョン',
    '3040520000' => 'レ・フィーエ (SSR)浴衣バージョン',
    '3040521000' => 'エルモート (SSR)浴衣バージョン',
    '3040524000' => 'アン (SSR)光属性バージョン',
    '3040529000' => 'コルル (SSR)土属性バージョン',
    '3040532000' => 'ヴァイト (SSR)風属性バージョン',
    '3040535000' => 'ネクタル (SSR)水属性バージョン',
    '3040547000' => 'メドゥーサ (SSR)リミテッドバージョン',
    '3040638000' => 'アンリエット (SSR)光属性バージョン',
    '3040647000' => 'アンスリア (SSR)水着バージョン',
    '3040648000' => 'アリア (SSR)浴衣バージョン',
    '3040659000' => 'イオ (SSR)土属性バージョン',
    '3040662000' => 'メグ＆まりっぺ (SSR)ドレスアップバージョン',
    '3040663000' => 'エウロペ (SSR)ドレスアップバージョン',
    '3040676000' => 'ウルキ (SSR)風属性バージョン',
    '3040678000' => 'バザラガ (SSR)リミテッドバージョン',
    '3040680000' => 'イーウィヤ (SSR)ハロウィンバージョン',
    '3040681000' => 'アズサ (SSR)ハロウィンバージョン',
    '3040682000' => 'ランドル (SSR)ハロウィンバージョン',
    '3040684000' => 'オイゲン (SSR)風属性バージョン',
    '3040685000' => 'アイル (SSR)火属性バージョン',
    '3040686000' => 'ファラ (SSR)',
    # No title stored, but their own page is (checked by game id on 2027-01-01)
    '3040458000' => 'ヤイア (SSR)',
    '3040459000' => 'ジャスミン (SSR)',
    '3040462000' => 'イカロス (SSR)',
    '3040464000' => 'ドロッセル (SSR)',
    '3040476000' => '虎杖悠仁＆伏黒 恵 (SSR)',
    '3040477000' => '釘崎野薔薇＆禪院真希 (SSR)',
    '3040481000' => 'ラガッツォ (SSR)',
    '3040482000' => 'メグ＆まりっぺ (SSR)',
    '3040483000' => 'パリス (SSR)',
    '3040486000' => 'カグヤ (SSR)',
    '3040490000' => 'サビルバラ (SSR)',
    '3040491000' => 'ウツセミ (SSR)',
    '3040492000' => 'ガブリエル (SSR)',
    '3040493000' => 'バロワ＆サーヤ (SSR)',
    '3040494000' => 'ボレミア (SSR)',
    '3040500000' => 'ローアイン (SSR)',
    '3040501000' => 'ウリエル (SSR)',
    '3040502000' => 'ハイラ (SSR)',
    '3040503000' => 'ティラ (SSR)',
    '3040504000' => '緑谷出久 (SSR)',
    '3040505000' => '爆豪勝己 (SSR)',
    '3040506000' => 'トガヒミコ (SSR)',
    '3040507000' => 'デリフォード (SSR)',
    '3040509000' => 'ユーリ (SSR)',
    '3040510000' => 'ロベルティナ (SSR)',
    '3040513000' => 'リチャード (SSR)',
    '3040514000' => 'サブリナ (SSR)',
    '3040516000' => 'ラジエル (SSR)',
    '3040522000' => 'ポチャッコ (SSR)',
    '3040523000' => 'スピナー (SSR)',
    '3040525000' => 'チチリ (SSR)',
    '3040528000' => 'アミ (SSR)',
    '3040530000' => 'クロエ (SSR)',
    '3040531000' => 'スイ (SSR)',
    '3040533000' => 'さと (SSR)',
    '3040534000' => 'ミリン (SSR)'
  }.freeze

  ENGLISH = {
    '3020019000' => 'Stan',
    '3030129000' => 'Stan (Event)',
    '3030262000' => 'Cassius (Event)',
    '3030271000' => 'Friday (Summer)',
    '3020023000' => 'Mary (Summer)',
    '3030142000' => 'Novei (Promo)',
    '3030144000' => 'Robertina (Promo)',
    '3040145000' => 'Olivia (Grand)',
    '3040256000' => 'Danua (Light)'
  }.freeze

  # Icon snapshot entries ([granblue_id, kind, position, ordinal] => [old name, new name]) for the
  # English pages above. The icons are the character's own (the snapshot is keyed by game id and
  # slot), but an entry applies only while its name matches the built skill's, and the old names
  # came from the wrong page. Renaming them keeps the icons when these characters are rebuilt.
  # Taken from a rebuild on the corrected pages; the comment is the icon.
  ICON_NAMES = {
    ['3020019000', 'ability', 2, 1] => %w[Protection Braver], # 33_1
    ['3020023000', 'ability', 1, 1] => ['Facsimile', 'Knock Over'], # 11_1
    ['3020023000', 'ability', 1, 2] => ['Facsimile', 'Knock Over'], # 11_1
    ['3020023000', 'ability', 2, 1] => ['Evil Eye', 'Threat'], # 32_1
    ['3030129000', 'ability', 2, 1] => %w[Braver Protection], # 56_3
    ['3030142000', 'ability', 1, 1] => ['Harmonisches Geigenspiel', 'Moderato'], # 62_3
    ['3030142000', 'ability', 1, 2] => ['Harmonisches Geigenspiel', 'Moderato'], # 62_3
    ['3030142000', 'ability', 2, 1] => ['Elegantes Solo', 'Concentrare'], # 62_3
    ['3030142000', 'ability', 2, 2] => ['Elegantes Solo', 'Concentrare'], # 62_3
    ['3030142000', 'ability', 3, 1] => ['Traumhafter Hoehepunkt', 'Finale'], # 17_1
    ['3030142000', 'support', 1, 1] => ['Flowing Concerto', 'Accentato'], # 55_3
    ['3030144000', 'ability', 1, 1] => ['Il Canto Azzurro', 'Animato'], # 62_3
    ['3030144000', 'ability', 1, 2] => ['Il Canto Azzurro', 'Animato'], # 62_3
    ['3030144000', 'ability', 2, 1] => ['Modi Sacri', 'Concentrare'], # 62_3
    ['3030144000', 'ability', 2, 2] => ['Modi Sacri', 'Concentrare'], # 62_3
    ['3030144000', 'ability', 3, 1] => ['Rivelazione a Fiato', 'Finale'], # 17_1
    ['3030144000', 'support', 1, 1] => ['Graceful Sonata', 'Accentato'], # 55_3
    ['3040145000', 'ability', 1, 1] => ['Darker than Dusk', 'Sterling Sea'], # 530_1
    ['3040145000', 'ability', 1, 2] => ['Darker than Dusk', 'Sterling Sea'], # 530_1
    ['3040145000', 'ability', 2, 1] => ['Close of Dawn', 'Peccatum Mortale'], # 531_1
    ['3040145000', 'ability', 2, 2] => ['Close of Dawn', 'Peccatum Mortale'], # 531_1
    ['3040145000', 'ability', 3, 1] => ['And Ever', 'Nevermore'], # 532_3
    ['3040145000', 'support', 1, 1] => ['Pursuit of True Freedom', 'A New Dusk Shall Dawn'], # 55_3
    ['3040145000', 'support', 2, 1] => ['Dark Angel of the Seal', 'Fallen Angel'] # 55_3
  }.freeze

  GAME_ID = /3\d{2}0\d{6}/

  def up
    transaction do
      en_titles = retitle(:wiki_en, ENGLISH)
      jp_titles = retitle(:wiki_ja, JAPANESE)
      en_pages = repair_pages('wiki_raw', ENGLISH.keys) { |body| body[/\|\s*id\s*=\s*(#{GAME_ID})/o, 1] }
      jp_pages = repair_pages('wiki_raw_jp', JAPANESE.keys) { |body| body.scan(GAME_ID).tally.max_by(&:last)&.first }
      say "characters.wiki_en: #{en_titles} retitled; English pages: #{en_pages[:removed]} removed, #{en_pages[:moved]} moved"
      say "characters.wiki_ja: #{jp_titles} retitled; Japanese pages: #{jp_pages[:removed]} removed, #{jp_pages[:moved]} moved"
      say "icon snapshot: #{rename_icons} entries renamed"
    end
  end

  def down
    # Nothing to undo: the old titles and pages belonged to other characters.
  end

  private

  def retitle(column, titles)
    titles.sum do |granblue_id, title|
      scope = Character.where(granblue_id: granblue_id)
      scope.where.not(column => title).or(scope.where(column => nil)).update_all(column => title)
    end
  end

  # Removes the listed characters' pages that belong to someone else, then gives each removed
  # page to the listed character it names when that character has no page left.
  def repair_pages(kind, granblue_ids)
    owners = Character.where(granblue_id: granblue_ids).pluck(:id, :granblue_id).to_h
    wrong = StoredSource.where(owner_type: 'Character', owner_id: owners.keys, kind: kind, key: '')
                        .select { |page| wrong_page?(kind, page.body, owners[page.owner_id]) { yield page.body } }
    StoredSource.where(id: wrong.map(&:id)).delete_all

    moved = wrong.count do |page|
      named = yield(page.body)
      target = owners.find { |_, granblue_id| granblue_id == named }&.first
      next false if target.nil? || StoredSource.exists?(owner_type: 'Character', owner_id: target, kind: kind, key: '')

      StoredSource.create!(page.attributes.except('id', 'created_at', 'updated_at').merge('owner_id' => target))
    end
    { removed: wrong.size - moved, moved: moved }
  end

  # Renames the snapshot entries still carrying an old name. The body keeps the export's format
  # (CharacterSkills::IconSnapshot.serialize): one entry per line.
  def rename_icons
    snapshot = StoredSource.find_by(owner_id: nil, kind: 'icon_snapshot', key: 'character_skills')
    return 0 if snapshot.nil?

    entries = JSON.parse(snapshot.body)
    renamed = entries.count do |entry|
      old_name, new_name = ICON_NAMES[entry.values_at('granblue_id', 'kind', 'position', 'ordinal')]
      next false unless old_name && entry['name_en'] == old_name

      entry['name_en'] = new_name
    end
    return 0 if renamed.zero?

    body = "[\n#{entries.map { |entry| "  #{JSON.generate(entry)}" }.join(",\n")}\n]\n"
    snapshot.update!(body: body, sha256: Digest::SHA256.hexdigest(body))
    renamed
  end

  def wrong_page?(kind, body, granblue_id)
    return body.exclude?(granblue_id) if kind == 'wiki_raw_jp'

    named = yield
    named.present? && named != granblue_id
  end
end
