# frozen_string_literal: true

# Charge attacks and support skills that gbf-wiki.com's pages don't list, mostly added by a
# final or transcendence uncap, so they get no Japanese name. This adds each name to the
# character's jp_skill_text source, which the build applies after the JP wiki, as
# AddFourthSkillJpNames did for fourth skills.
#
# Each name is from the character's GameWith article. Those marked * match kamigame's page;
# kamigame doesn't list the others yet. GameWith's half-width ･ is written ・, as
# gbf-wiki.com does. Sturm's name and description are the game's own, from its detail screen.
#
# Existing entries are kept, and an entry for the same skill is never replaced. Rerunnable.
# Nothing is queued here: the build picks the rows up through their fingerprints.
class AddFinalUncapSkillJpNames < ActiveRecord::Migration[8.1]
  SOURCE = 'GameWith character article'
  STURM_DESCRIPTION = '火属性ダメージ(特大)/レックレスレイドが即時使用可能/強化アビリティの再使用間隔を2ターン短縮'
  # granblue_id => { article:, skills: [[kind, position, ordinal (nil: every version), name, description (optional)]] }
  NAMES = {
    '3030065000' => { article: 21186, skills: [['ougi', 1, 2, 'インヒューマン・ランペイジ']] }, # Amira
    '3040024000' => { article: 21046, skills: [['ougi', 1, 2, 'エルーゾン・リート'], # Sophia *
                                               ['support', 2, nil, '聖女の祈祷'], # *
                                               ['support', 3, nil, '巡礼の果て']] }, # *
    '3040085000' => { article: 30929, skills: [['ougi', 1, 2, 'ガイア・サヴマ']] }, # Nemone *
    '3040086000' => { article: 33150, skills: [['ougi', 1, 2, '双覇戴天竜槍']] }, # Forte *
    '3040115000' => { article: 54097, skills: [['ougi', 1, 2, 'フロム・インフェルノ', STURM_DESCRIPTION]] }, # Sturm
    '3040159000' => { article: 102101, skills: [['ougi', 1, 2, 'サンテブリッツ']] }, # Cucouroux *
    '3040160000' => { article: 144750, skills: [['ougi', 1, 3, 'ディケー・ミセリコルディア']] }, # Maria Theresa
    '3040161000' => { article: 144749, skills: [['ougi', 1, 3, 'クリムゾン・ダイヤモンド']] }, # Fraux
    '3040163000' => { article: 144745, skills: [['ougi', 1, 3, 'アストラル・ヴァーグ']] }, # Estarriola
    '3040164000' => { article: 144748, skills: [['ougi', 1, 3, 'ゴールデンハレーション']] }, # Caim
    '3040166000' => { article: 144743, skills: [['support', 4, nil, '皇帝の正位置']] }, # Katzelia *
    '3040169000' => { article: 144747, skills: [['ougi', 1, 3, 'トーテンタンツ・カルヴァリア']] }, # Nier
    '3040171000' => { article: 107513, skills: [['ougi', 1, 2, '万象無極陣']] }, # Cain *
    '3040174000' => { article: 109420, skills: [['ougi', 1, 2, 'フル・ブラスト']] }, # Wulf and Renie
    '3040203000' => { article: 138827, skills: [['ougi', 1, 2, 'ウィスパー・エッジ']] }, # Tanya *
    '3040204000' => { article: 141242, skills: [['ougi', 1, 2, '猫猫ダブルスマッシャー']] }, # Sen *
    '3040244000' => { article: 176456, skills: [['ougi', 1, 2, '天弓・星縫']] }, # Shitori *
    '3040356000' => { article: 294322, skills: [['ougi', 1, 2, '紅蓮燎原絶火']] }, # Elmott *
    '3040441000' => { article: 381020, skills: [['ougi', 1, 2, '卯化登仙']] } # Makura *
  }.freeze
  SKILL_KEY = %w[kind position ordinal].freeze

  def up
    stored = Hash.new(0)
    Character.without_skill_build do
      NAMES.each do |granblue_id, entry|
        character = Character.find_by(granblue_id: granblue_id, style_swap: false)
        next stored[:missing] += 1 unless character

        stored[Source.put(character, :jp_skill_text, merged(character, entry), fetched_at: nil).status] += 1
      end
    end
    say "jp_skill_text: #{stored.sort.map { |status, count| "#{count} #{status}" }.join(', ')}"
  end

  def down
    # Nothing to undo: the names stay correct, and the rows hold other entries too.
  end

  private

  def merged(character, entry)
    current = character.jp_skill_text || { 'source' => "#{SOURCE} #{entry[:article]}", 'skills' => [] }
    taken = current['skills'].map { |skill| skill.values_at(*SKILL_KEY) }
    added = entry[:skills].filter_map do |kind, position, ordinal, name, description|
      next if taken.include?([kind, position, ordinal])

      { 'kind' => kind, 'position' => position, 'ordinal' => ordinal, 'name_jp' => name, 'description_jp' => description }.compact
    end
    current.merge('skills' => current['skills'] + added)
  end
end
