# frozen_string_literal: true

# The game's Journal pages (/archive/{npc,weapon,summon}_detail), cut down to what
# GachaSimulation::UnitImport reads. Copied from real pages of January 2027; the
# account's own fields are made up.
module JournalPayloads
  def journal_character(**changes)
    { 'id' => '3040692000', 'name' => 'Miamint', 'style' => 1, 'default_attack' => '1850', 'default_hp' => '230',
      'max_attack' => '9850', 'max_hp' => '1230', 'comment' => 'A girl from the earth found her first friend in the sky.',
      'type' => '2', 'weapon' => '1,9', 'rarity' => '4', 'series_id' => [''], 'specialty_weapon' => %w[1 9],
      'max_level' => 80, 'ability' => { '1' => { 'name' => 'Oscillate Alacer +' } }, 'tribe' => '7', 'tribe_2' => '',
      'attribute' => 5, 'user_npc_id' => 1, 'npc_id_list' => { '3328' => ['3040692000'] } }.merge(changes.stringify_keys)
  end

  def journal_weapon(**changes)
    { 'id' => '1040030000', 'name' => 'Ragnarok', 'series_id' => '2', 'series_name' => '[Grand Weapons]',
      'default_attack' => '466', 'default_hp' => '38', 'max_attack' => 3326, 'max_hp' => 289,
      'comment' => "An ominous greatsword bearing the name of the gods' end.", 'attribute' => '6', 'kind' => '1',
      'rarity' => '4', 'special_skill' => { 'name' => 'Aleyda Scourge' }, 'max_level' => 150, 'user_level' => '40',
      'num' => 2 }.merge(changes.stringify_keys)
  end

  def journal_summon(**changes)
    { 'id' => 2_040_467_000, 'name' => 'Luminary Knights', 'series_name' => '[Providence Series]', 'default_attack' => '367',
      'max_attack' => 3142, 'default_hp' => '130', 'max_hp' => 1101, 'comment' => 'Their covenant with the Astrals long since passed.',
      'attribute' => '4', 'rarity' => '4', 'special_skill' => { 'name' => 'Audience with the King' }, 'kind' => nil,
      'max_level' => 150, 'num' => 0 }.merge(changes.stringify_keys)
  end
end

RSpec.configure { |config| config.include JournalPayloads }
