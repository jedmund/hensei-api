# frozen_string_literal: true

# Weapons and summons whose max HP and attack were saved as 0 because their gbf.wiki page didn't
# list them yet. Only stats that are still 0 or empty are filled. Also swaps back Sole Intenso's
# level 1 attack and level 100 HP. Rerunnable.
class FillMissingMaxStats < ActiveRecord::Migration[8.1]
  # From gbf.wiki, checked against Kamigame and GameWith where they list the same level.
  # Oliver's are from Kamigame and GameWith.
  LISTED = {
    # Lilac Comb
    '1030008900' => { min_hp: 26, max_hp: 150, min_atk: 284, max_atk: 1732 },
    # Demonsword of Mortality Verboten
    '1040029000' => { max_hp: 199, max_atk: 2337 },
    # Cometa Sica
    '1040121300' => { max_hp: 279, max_hp_flb: 338, max_atk: 2295, max_atk_flb: 2773 },
    # Demonspear of Prosperity Verboten
    '1040220800' => { max_hp: 225, max_atk: 2207 },
    # Flowering Twilight
    '1040422000' => { min_hp: 55, max_hp: 294, max_hp_flb: 354, min_atk: 324, max_atk: 2118, max_atk_flb: 2567 },
    # Ouranosphaira Ravdos
    '1040424400' => { max_hp: 261, max_hp_flb: 316, max_atk: 2386, max_atk_flb: 2888 },
    # Cyclestaff of Mortality Verboten
    '1040425500' => { max_hp: 273, max_atk: 1964 },
    # Oliver
    '1040501600' => { max_hp: 170, max_atk: 2571 },
    # Deathcannon of Prosperity Verboten
    '1040518800' => { max_hp: 158, max_atk: 2543 },
    # Blazefist of Prosperity Verboten
    '1040621400' => { max_hp: 234, max_atk: 2161 },
    # Terrorbow of Mortality Verboten
    '1040714900' => { max_hp: 209, max_atk: 2336 },
    # Unsigned Kaneshige
    '1040909300' => { max_hp: 181, max_atk: 2565 },
    # Onmyoji's Reito
    '1040917300' => { max_hp: 199, max_hp_flb: 240, max_atk: 2714, max_atk_flb: 3285 },
    # Sword of Resolve
    '1040030100' => { max_hp: 222, max_atk: 2477 },
    # Twelfth Cane of the Passel
    '1040426600' => { max_hp: 284, max_atk: 2168 }
  }.freeze

  # No source lists level 100 for these, so it's worked out from levels 1 and 150:
  # (4 * level 150 + level 1) / 5, which fits almost every SSR weapon released since 2024.
  CALCULATED = {
    # Armstrong Family Sword
    '1040029600' => { max_hp: 221, max_atk: 2482 },
    # Flame Alchemy Gloves
    '1040621700' => { max_hp: 245, max_atk: 2364 },
    # Fifth Bottle of the Flight
    '1040622100' => { max_hp: 245, max_atk: 2364 },
    # Crimson Lordkeeper
    '1040919000' => { max_hp: 190, max_atk: 2657 }
  }.freeze

  # From gbf.wiki
  SUMMONS = {
    # Alphonse Elric
    '2040455000' => { max_hp: 635, max_atk: 1147 },
    # Alex Louis Armstrong
    '2040456000' => { max_hp: 821, max_atk: 1997 }
  }.freeze

  SOLE_INTENSO = '1040619100'

  WEAPONS = { **LISTED, **CALCULATED }.freeze

  def up
    weapons = WEAPONS.sum { |granblue_id, stats| fill(Weapon, granblue_id, stats) }
    summons = SUMMONS.sum { |granblue_id, stats| fill(Summon, granblue_id, stats) }
    swapped = Weapon.where(granblue_id: SOLE_INTENSO, max_hp: 421, min_atk: 235)
                    .update_all(max_hp: 235, min_atk: 421, updated_at: Time.current)
    say "#{weapons} weapon stats and #{summons} summon stats filled, #{swapped} weapon corrected"
  end

  def down
    # Nothing to undo: the stats stay correct.
  end

  private

  def fill(model, granblue_id, stats)
    stats.sum do |column, value|
      model.where(granblue_id: granblue_id, column => [nil, 0]).update_all(column => value, updated_at: Time.current)
    end
  end
end
