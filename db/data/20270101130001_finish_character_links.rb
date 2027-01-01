# frozen_string_literal: true

# Links the last 64 characters to Kamigame, and corrects six rows:
# - SR Malinda's attack and defense forms linked to the balanced form's Kamigame page.
# - SR Cassius and SR Friday (Summer) had the SSR version's GameWith article.
# - Lagrange and Lagrange Mk II had each other's Japanese name, so the GameWith link filled
#   by name went to Mk II. (gbf.wiki: Mk II is ラグランジュ・リビルド.)
#
# Only the blank or known wrong values are changed. update_all keeps the skill builds from
# running; the renamed weapons' search documents are refreshed by hand. Rerunnable.
class FinishCharacterLinks < ActiveRecord::Migration[8.1]
  # granblue_id => page under キャラクター/, each matched to its version by the page title
  KAMIGAME = {
    '3040472000' => 'SSR水着フェディエル',
    '3040473000' => 'SSR水着ユリウス',
    '3040474000' => 'SSR水着アリーザ',
    '3040475000' => 'SSR水着サーヴァンツ',
    '3040476000' => 'SSR虎杖悠仁＆伏黒恵',
    '3040477000' => 'SSR釘崎野薔薇＆禪院真希',
    '3040478000' => 'SSR浴衣ヴァンピィ',
    '3040479000' => 'SSR浴衣アニラ',
    '3040480000' => 'SSR水着セルエル',
    '3040481000' => 'SSRラガッツォ',
    '3040482000' => 'SSRメグ＆まりっぺ',
    '3040483000' => 'SSRパリス',
    '3040484000' => 'SSR風キャサリン',
    '3040485000' => 'SSR光ジークフリート',
    '3040486000' => 'SSRカグヤ',
    '3040487000' => 'SSRハロウィンティコ',
    '3040488000' => 'SSRハロウィンビカラ',
    '3040489000' => 'SSRハロウィンダーント',
    '3040490000' => 'SSRサビルバラ',
    '3040491000' => 'SSRウツセミ',
    '3040492000' => 'SSRガブリエル',
    '3040493000' => 'SSRそれゆけバロワ探偵事務所',
    '3040494000' => 'SSRボレミア',
    '3040495000' => 'SSRクリスマスユニ',
    '3040496000' => 'SSRクリスマスイルノート',
    '3040497000' => 'SSRクリスマスシャレム',
    '3040498000' => 'SSRクリスマスノア',
    '3040500000' => 'SSRローアイン',
    '3040501000' => 'SSRウリエル',
    '3040502000' => 'SSRハイラ',
    '3040503000' => 'SSRティラ',
    '3040504000' => 'SSR緑谷出久',
    '3040505000' => 'SSR爆豪勝己',
    '3040506000' => 'SSRトガヒミコ',
    '3040507000' => 'SSRデリフォード',
    '3040508000' => 'SSR土オリヴィエ',
    '3040509000' => 'SSRユーリ',
    '3040510000' => 'SSRロベルティナ',
    '3040511000' => 'SSRバレンタインネハン',
    '3040512000' => 'SSRバレンタインシンダラ',
    '3040513000' => 'SSRリチャード',
    '3040514000' => 'SSRサブリナ',
    '3040515000' => 'SSRリミテッドサンダルフォン',
    '3040516000' => 'SSRラジエル',
    '3040517000' => 'SSR水着メイガス',
    '3040518000' => 'SSR水着ホルス',
    '3040519000' => 'SSRフェニー',
    '3040520000' => 'SSR浴衣レフィーエ',
    '3040521000' => 'SSR浴衣エルモート',
    '3040522000' => 'SSRポチャッコ',
    '3040523000' => 'SSRスピナー',
    '3040524000' => 'SSR光アン',
    '3040525000' => 'SSRチチリ',
    '3040528000' => 'SSRアミ',
    '3040529000' => 'SSR土コルル',
    '3040530000' => 'SSRクロエ',
    '3040531000' => 'SSRスイ',
    '3040532000' => 'SSR風ヴァイト',
    '3040533000' => 'SSRさと',
    '3040534000' => 'SSR風ミリン',
    '3040535000' => 'SSR水ネクタル',
    '3040536000' => 'SSRオロロジャイア',
    '3040537000' => 'SSR水着テフヌト',
    '3040538000' => 'SSR水着ラジエル'
  }.freeze

  MALINDA_BALANCED = 'SRベス（バランス）'
  MALINDA = {
    '3030093000-1' => 'SRベス（攻撃）',
    '3030093000-3' => 'SRベス（防御）'
  }.freeze

  # granblue_id => [wrong article, right article]
  GAMEWITH = {
    '3030262000' => %w[262194 136522],
    '3030271000' => %w[381681 158965]
  }.freeze

  LAGRANGE = '1040617900'
  LAGRANGE_MK_II = '1040618000'
  LAGRANGE_ARTICLE = '423931'

  def up
    linked = KAMIGAME.sum { |granblue_id, page| link(granblue_id, from: [nil, ''], page: page) }
    linked += MALINDA.sum do |granblue_id, page|
      link(granblue_id, from: "キャラクター/#{MALINDA_BALANCED}", page: page)
    end
    corrected = GAMEWITH.sum do |granblue_id, (wrong, right)|
      change(Character.where(granblue_id: granblue_id, gamewith: wrong), gamewith: right)
    end
    say "characters: #{linked} linked to Kamigame, #{corrected} GameWith links corrected"
    fix_lagrange
  end

  def down
    # Nothing to undo: the values stay correct, and editors may have changed them.
  end

  private

  def link(granblue_id, from:, page:)
    change(Character.where(granblue_id: granblue_id, kamigame: from), kamigame: "キャラクター/#{page}")
  end

  def fix_lagrange
    change(Weapon.where(granblue_id: LAGRANGE_MK_II, gamewith: LAGRANGE_ARTICLE), gamewith: nil)
    change(Weapon.where(granblue_id: LAGRANGE, gamewith: [nil, '']), gamewith: LAGRANGE_ARTICLE)
    rename(LAGRANGE, from: 'ラグランジュ・リビルド', to: 'ラグランジュ')
    rename(LAGRANGE_MK_II, from: 'ラグランジュ', to: 'ラグランジュ・リビルド')
  end

  def rename(granblue_id, from:, to:)
    return if change(Weapon.where(granblue_id: granblue_id, name_jp: from), name_jp: to).zero?

    Weapon.find_by!(granblue_id: granblue_id).update_pg_search_document
  end

  def change(rows, values)
    rows.update_all(values.merge(updated_at: Time.current))
  end
end
