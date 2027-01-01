# frozen_string_literal: true

# Nine items with a wrong Japanese name, each checked against gbf.wiki and at least one of
# GameWith, Kamigame and gbf-wiki.com (by game ID where the site has one). Links that the
# wrong name had left empty or pointed elsewhere are set too.
#
# Habotan had Gentiana's name, so Gentiana's gbf-wiki.com page was stored for it and gave it
# her aura's Japanese name. Both are removed; the page can be fetched again.
#
# Each value is changed only while it's the wrong one. update_all keeps the skill builds from
# running; the search documents are refreshed by hand. Rerunnable.
class FixWrongJapaneseNames < ActiveRecord::Migration[8.1]
  # model => { granblue_id => { column => [wrong, right] } }
  CHANGES = {
    'Character' => {
      '3040594000' => { name_jp: %w[小林裕介 コウ] },
      '3040646000' => { name_jp: %w[鎮魂の宵狼 ユーステス] },
      '3040298000' => { name_jp: %w[Gawain ガウェイン] }
    },
    'Weapon' => {
      '1040113000' => { name_jp: %w[橄欖の護剣 風信子の護剣] },
      '1040513500' => { name_jp: %w[風信子の弩 橄欖の弩], kamigame: [nil, '武器/SSR/橄欖の弩'] },
      '1040220800' => { name_jp: %w[禁栄の楔槍 禁栄の禍槍] },
      '1040815700' => { name_jp: %w[ディアイテシア ディアテシア], kamigame: [nil, '武器/SSR/ディアテシア'] },
      '1040912400' => { name_jp: %w[イーウィヤピーク イーウィヤ・ビーク], kamigame: [nil, '武器/SSR/イーウィヤ・ビーク'],
                        gamewith: %w[218570 302526] }
    },
    'Summon' => {
      '2040341000' => { name_jp: %w[蒼紅之舞・竜胆 蒼紅之舞・葉牡丹], aura_name_jp: ['九王家の威信', nil] }
    }
  }.freeze

  HABOTAN = '2040341000'
  GENTIANA = '2040248000'

  def up
    CHANGES.each do |model, items|
      items.each { |granblue_id, columns| correct(model.constantize, granblue_id, columns) }
    end
    remove_gentianas_page
  end

  def down
    # Nothing to undo: the values stay correct, and editors may have changed them.
  end

  private

  def correct(model, granblue_id, columns)
    changed = columns.sum do |column, (wrong, right)|
      model.where(granblue_id: granblue_id, column => wrong || [nil, ''])
           .update_all(column => right, updated_at: Time.current)
    end
    return if changed.zero?

    say "#{model.name} #{granblue_id}: #{changed} values corrected"
    model.where(granblue_id: granblue_id).find_each(&:update_pg_search_document)
  end

  def remove_gentianas_page
    habotan = Summon.find_by(granblue_id: HABOTAN)
    return unless habotan

    removed = Source.where(owner: habotan, kind: 'wiki_raw_jp')
                    .where('body LIKE ? AND body NOT LIKE ?', "%#{GENTIANA}%", '%葉牡丹%').delete_all
    say "Habotan: #{removed} wrong page removed"
  end
end
