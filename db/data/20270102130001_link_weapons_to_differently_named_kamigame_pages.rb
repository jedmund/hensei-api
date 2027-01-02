# frozen_string_literal: true

# Kamigame pages that exist but aren't named after our Japanese name, so they can't be worked
# out from it. Only empty links are filled. Rerunnable.
class LinkWeaponsToDifferentlyNamedKamigamePages < ActiveRecord::Migration[8.1]
  # Kamigame spells the name its own way; ours matches the wiki.
  SPELLED_DIFFERENTLY = {
    '1030900000' => '武器/SR/虎徹',
    '1040414000' => '武器/SSR/メドゥシアナステッキ',
    '1040607400' => '武器/SSR/ローズクリスタルクロウ'
  }.freeze

  # Revenant weapons have a page per upgrade stage and element. 煌 is the element-changed stage
  # and 白天 the last one, both in light, the element all ten start in.
  REVENANT = {
    '1040002500' => '武器/SSR/七星剣・煌',
    '1040003700' => '武器/SSR/七星剣・白天',
    '1040102300' => '武器/SSR/四天刃・煌',
    '1040103100' => '武器/SSR/四天刃・白天',
    '1040202200' => '武器/SSR/一伐槍・煌',
    '1040203100' => '武器/SSR/一伐槍・白天',
    '1040301700' => '武器/SSR/三寅斧・煌',
    '1040302400' => '武器/SSR/三寅斧・白天',
    '1040402100' => '武器/SSR/五神杖・煌',
    '1040403100' => '武器/SSR/五神杖・白天',
    '1040501000' => '武器/SSR/十狼雷・煌',
    '1040501700' => '武器/SSR/十狼雷・白天',
    '1040601100' => '武器/SSR/六崩拳・煌',
    '1040601800' => '武器/SSR/六崩拳・白天',
    '1040701100' => '武器/SSR/二王弓・煌',
    '1040701800' => '武器/SSR/二王弓・白天',
    '1040800500' => '武器/SSR/九界琴・煌',
    '1040801400' => '武器/SSR/九界琴・白天',
    '1040900700' => '武器/SSR/八命切・煌',
    '1040901400' => '武器/SSR/八命切・白天'
  }.freeze

  # Kamigame has no page for a Revans weapon's Mk II; its own list uses the original's.
  REVANS_MK2 = {
    '1040025100' => '武器/SSR/滅尽剣',
    '1040025200' => '武器/SSR/セッテ・ディ・スパーダ',
    '1040117600' => '武器/SSR/コンコルディア',
    '1040117700' => '武器/SSR/竜伐の剛牙',
    '1040316700' => '武器/SSR/竜伐の撃爪',
    '1040316900' => '武器/SSR/ビエント・ディ・スパーダ',
    '1040422300' => '武器/SSR/フォービドゥンアガスティ',
    '1040618000' => '武器/SSR/ラグランジュ',
    '1040713000' => '武器/SSR/必滅弓',
    '1040816100' => '武器/SSR/フォーセイクンアガスティ',
    '1040915900' => '武器/SSR/シュレディンガー',
    '1040916000' => '武器/SSR/シンメトリア'
  }.freeze

  # Demonspear of Prosperity Verboten (禁栄の禍槍), whose page only has an ID.
  ID_ONLY = { '1040220800' => 'page/402294012343490915' }.freeze

  LINKS = { **SPELLED_DIFFERENTLY, **REVENANT, **REVANS_MK2, **ID_ONLY }.freeze

  def up
    filled = LINKS.sum do |granblue_id, path|
      Weapon.where(granblue_id: granblue_id, kamigame: [nil, '']).update_all(kamigame: path, updated_at: Time.current)
    end
    say "#{filled} Kamigame links filled"
  end

  def down
    # Nothing to undo: the links stay correct.
  end
end
