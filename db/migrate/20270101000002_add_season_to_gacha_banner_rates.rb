# frozen_string_literal: true

# The season the game's rates mark a limited item with, e.g. "(Holiday)"; nil for
# the rest. Decides a new item's pools (GachaSimulation::UnitPools).
class AddSeasonToGachaBannerRates < ActiveRecord::Migration[8.1]
  def change
    add_column :gacha_banner_rates, :season, :string
  end
end
