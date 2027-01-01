# frozen_string_literal: true

# Midsummer's Repose (1040024800, 盛夏と休息の剣) and Flowering Twilight (1040422000,
# 夏の宵・紫陽) had each other's Japanese name, so the Kamigame, GameWith and gbf-wiki.com
# links matched by name were swapped as well. Checked in the game and on gbf.wiki.
#
# Each value is changed only while it's the other weapon's. update_all keeps the skill
# builds from running; the search documents are refreshed by hand. Rerunnable.
class SwapMidsummersReposeAndFloweringTwilight < ActiveRecord::Migration[8.1]
  REPOSE = { name_jp: '盛夏と休息の剣', kamigame: '武器/SSR/盛夏と休息の剣', gamewith: '412898',
             wiki_ja: '武器/盛夏と休息の剣 (SSR)' }.freeze
  TWILIGHT = { name_jp: '夏の宵・紫陽', kamigame: '武器/SSR/夏の宵・紫陽', gamewith: '412896',
               wiki_ja: '武器/夏の宵・紫陽 (SSR)' }.freeze

  def up
    correct('1040024800', from: TWILIGHT, to: REPOSE)
    correct('1040422000', from: REPOSE, to: TWILIGHT)
  end

  def down
    # Nothing to undo: the values stay correct, and editors may have changed them.
  end

  private

  def correct(granblue_id, from:, to:)
    changed = to.sum do |column, value|
      Weapon.where(granblue_id: granblue_id, column => from[column])
            .update_all(column => value, updated_at: Time.current)
    end
    say "#{granblue_id}: #{changed} values corrected"
    Weapon.find_by!(granblue_id: granblue_id).update_pg_search_document if changed.positive?
  end
end
