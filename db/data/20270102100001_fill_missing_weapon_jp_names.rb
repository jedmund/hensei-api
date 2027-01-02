# frozen_string_literal: true

# The 69 R and SR weapons without a Japanese name. Each name is the jpname on the weapon's
# stored gbf.wiki page, and matches gbf-wiki.com's 武器R / 武器SR list by game ID. Kamigame has
# a page under each name too, which fills the weapon's missing link.
#
# Fills blanks only, so an editor's values stay. update_all keeps the skill builds from
# running; the search documents are refreshed by hand. Rerunnable.
class FillMissingWeaponJpNames < ActiveRecord::Migration[8.1]
  NAMES = {
    '1020000400' => 'サンダーレイピア', # Thunder Rapier
    '1020001800' => 'サイフォス', # Xiphos
    '1020001900' => 'トゥハンドソード', # Two-Handed Sword
    '1020002400' => 'ホワイトソード', # White Sword
    '1020002700' => '焼鏝', # Vintage Flat Iron
    '1020100400' => 'キーラ', # Kila
    '1020101100' => 'ウォーターククリ', # Water Kukri
    '1020300000' => 'タバール', # Tabar
    '1020300200' => 'サンダーカリンガ', # Thunder Kalinga Axe
    '1020301700' => 'ウィンドアックス', # Wind Axe
    '1020400800' => 'ウォーターロッド', # Water Rod
    '1020401500' => 'ザ・クロス', # The Cross
    '1020401700' => 'ウィンドロッド', # Wind Rod
    '1020402400' => '松明', # Torch
    '1020600100' => 'パタ', # Pata
    '1020600600' => '疾風のバンテージ', # Whirlwind Wraps
    '1020600900' => '清流のバンテージ', # Tidal Wraps
    '1020601300' => 'トンファー', # Tonfa
    '1020700100' => 'ウォーボウ', # War Bow
    '1020700200' => 'ラップドボウ', # Wrapped Bow
    '1030005900' => 'ホワイトフラッグ', # White Flag
    '1030006000' => 'アクアブレード', # Aquablade
    '1030006100' => 'グレートソード', # Grand Edge
    '1030006300' => 'トゥルーティアー', # True Teardrop
    '1030006500' => 'ブロッサムグラス', # Bottle o' Blossoms
    '1030006900' => 'ソード・オブ・ソーサリー', # Sword of Sorcery
    '1030007000' => '銀のハリセン', # Silver Fan
    '1030007100' => 'シルバーショテル', # Silver Shotel
    '1030007400' => 'キリジ', # Kilij
    '1030007500' => 'バリザルド', # Balisarde
    '1030007700' => '年季の入った焼鏝', # Time-Tested Iron
    '1030007900' => 'プライドソード', # Prideful Sword
    '1030008200' => 'おサムライソード', # Samurai Sword
    '1030008400' => 'アオハル', # Jeunesse
    '1030105100' => 'ウィルムスクロウ', # Wyrm Claw
    '1030105400' => 'カッツバルゲル', # Katzbalger
    '1030205600' => 'ブロッケンランス', # Brocken Lance
    '1030205700' => 'インスパールランス', # Lance d'Espoir
    '1030206400' => '丈八蛇矛', # Serpentine Longspear
    '1030206600' => 'マッチョハントウェポン', # Macho Hunter Weapon
    '1030206800' => 'ディヴァインスピア', # Divine Spear
    '1030207000' => 'リュミエールフラッグ', # Lumiel Banner
    '1030303900' => 'ホーリーアクス', # Holy Axe
    '1030404500' => '神秘の仙杖', # Nature's Mystery
    '1030404600' => '氷枝杖', # Ice Bough Staff
    '1030404900' => 'アーソン・リンク', # Arson Link
    '1030405100' => '星探の旅杖', # Staff of the Star Seeker
    '1030405300' => 'トゥグリル', # Tughril
    '1030405900' => 'リプディエートスタッフ', # Staff of Refusal
    '1030504000' => 'ドルフェーン', # Dolphin
    '1030504200' => 'ハンディ・アークゥイバス', # Handy Arquebus
    '1030504400' => 'アルビオン制式ボルト', # Standard Albion Bolt
    '1030504500' => 'ハンターライフル', # Hunter's Rifle
    '1030504900' => 'シグナルバレット', # Signal Flare
    '1030505300' => 'ジーニアス・ジーニアス', # Genius Squared
    '1030505400' => 'オブ・ゴールド', # Goldie
    '1030505500' => 'ミスリルボルト', # Mythril Bolt
    '1030605400' => 'クルエルクロー', # Cruel Claw
    '1030605800' => 'ヴァンプネイル', # Vampire's Nail
    '1030606200' => 'タムタム麺', # Red-Hot Noodles
    '1030606400' => 'クロコダイルグローブ', # Crocskin Glove
    '1030606500' => 'スダルサナ', # Sudarshana
    '1030606700' => 'ミスリルトンファー', # Mythril Tonfa
    '1030606900' => 'ライト・ビートプレート', # Epoxy Boogie Plates
    '1030608200' => 'コーヒーカップ', # Demitasse
    '1030704100' => 'スリングショット', # Slingshot
    '1030803400' => 'バードハミング', # Humming Bard
    '1030902000' => '彷徨の刃', # Wandering Blade
    '1030902800' => '無銘刀' # Unsigned Blade
  }.freeze

  RARITY_FOLDERS = { '102' => 'R', '103' => 'SR' }.freeze

  def up
    names = NAMES.sum { |granblue_id, name_jp| fill(granblue_id, :name_jp, name_jp) }
    links = NAMES.sum do |granblue_id, name_jp|
      fill(granblue_id, :kamigame, "武器/#{RARITY_FOLDERS.fetch(granblue_id.first(3))}/#{name_jp}")
    end
    Weapon.where(granblue_id: NAMES.keys).find_each(&:update_pg_search_document)
    say "#{names} Japanese weapon names and #{links} Kamigame links filled"
  end

  def down
    # Nothing to undo: the values stay correct.
  end

  private

  def fill(granblue_id, column, value)
    Weapon.where(granblue_id: granblue_id, column => [nil, '']).update_all(column => value, updated_at: Time.current)
  end
end
