# frozen_string_literal: true

# Katzelia's gbf-wiki.com page doesn't list the support skill learned at Lv90, so it has no
# Japanese text of its own. This adds its name (GameWith and kamigame agree) to the
# jp_skill_text source, beside the entries already there. Rerunnable.
class NameKatzeliasSecondSupportSkill < ActiveRecord::Migration[8.1]
  KATZELIA = '3040166000'
  SKILL = { 'kind' => 'support', 'position' => 2, 'name_jp' => '審判の吹奏' }.freeze

  def up
    character = Character.find_by(granblue_id: KATZELIA, style_swap: false)
    return unless character

    current = character.jp_skill_text || { 'source' => 'GameWith character article 144743', 'skills' => [] }
    return if current['skills'].any? { |skill| skill.values_at('kind', 'position') == SKILL.values_at('kind', 'position') }

    Character.without_skill_build do
      Source.put(character, :jp_skill_text, current.merge('skills' => current['skills'] + [SKILL]), fetched_at: nil)
    end
  end

  def down
    # Nothing to undo: the name stays correct.
  end
end
