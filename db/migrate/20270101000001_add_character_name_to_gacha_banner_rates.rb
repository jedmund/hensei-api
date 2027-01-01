# frozen_string_literal: true

# The character a weapon recruits, as the game's rates name it. A new weapon is
# linked to its character by it (GachaSimulation::UnitImport).
class AddCharacterNameToGachaBannerRates < ActiveRecord::Migration[8.1]
  def change
    add_column :gacha_banner_rates, :character_name, :string
  end
end
