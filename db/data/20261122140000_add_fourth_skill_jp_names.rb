# frozen_string_literal: true

# Ten characters' gbf-wiki.com pages stop at their third ability: the fourth, added with
# their final uncap, isn't on the page, so it gets no Japanese text. GameWith's character
# articles list it; this stores each one's name as the character's jp_skill_text source,
# which the build applies after the JP wiki (game data still wins), as for Lecia (D38).
#
# Each name was checked against kamigame's character page; GameWith misspells Sophia's, so
# hers is kamigame's (Sternenwunsch). GameWith's half-width ･ is written ・, as gbf-wiki.com does.
# Names only: GameWith's effect text is its own summary, not the game's. A name without an
# ordinal goes on every version of the slot; Makura's transform has its own.
# Idempotent (Source.put writes only a changed body). Nothing is queued here: the build
# picks the rows up through their fingerprints.
class AddFourthSkillJpNames < ActiveRecord::Migration[8.1]
  SOURCE = 'GameWith character article'
  NAMES = {
    '3040024000' => { article: 21046, names: ['シュテルン・ヴンシュ'] }, # Sophia (GameWith: ヴラシュ, a typo)
    '3040085000' => { article: 30929, names: ['パレ・コイ'] }, # Nemone
    '3040086000' => { article: 33150, names: ['天翔黒竜翼撃'] }, # Forte
    '3040115000' => { article: 54097, names: ['ブレイド・ロアー'] }, # Sturm
    '3040171000' => { article: 107513, names: ['神算鬼謀'] }, # Cain
    '3040174000' => { article: 109420, names: ['リーベン・デア・ヴォルフ'] }, # Wulf and Renie
    '3040203000' => { article: 138827, names: ['ムーンアサルト'] }, # Tanya
    '3040204000' => { article: 141242, names: ['絶旋風'] }, # Sen
    '3040244000' => { article: 176456, names: ['綾星神火箭'] }, # Shitori
    '3040441000' => { article: 381020, names: %w[卯為転変 卯為転変・跳] } # Makura (and its transform)
  }.freeze

  def up
    stored = Hash.new(0)
    Character.without_skill_build do
      NAMES.each do |granblue_id, entry|
        character = Character.find_by(granblue_id: granblue_id, style_swap: false)
        next stored[:missing] += 1 unless character

        stored[Source.put(character, :jp_skill_text, text(entry), fetched_at: nil).status] += 1
      end
    end
    say "fourth-skill jp_skill_text: #{stored.sort.map { |status, count| "#{count} #{status}" }.join(', ')}"
  end

  def down
    Character.without_skill_build do
      Character.where(granblue_id: NAMES.keys, style_swap: false).find_each do |character|
        Source.put(character, :jp_skill_text, nil)
      end
    end
  end

  private

  def text(entry)
    names = entry[:names]
    skills = names.each_with_index.map do |name, index|
      { 'kind' => 'ability', 'position' => 4, 'name_jp' => name }.merge(names.one? ? {} : { 'ordinal' => index + 1 })
    end
    { 'source' => "#{SOURCE} #{entry[:article]}", 'skills' => skills }
  end
end
