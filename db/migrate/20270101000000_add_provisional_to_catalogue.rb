# frozen_string_literal: true

# Marks units added from the game when a banner started (GachaSimulation::UnitImport),
# before anyone has checked them: gender, pools and Japanese names may be missing.
class AddProvisionalToCatalogue < ActiveRecord::Migration[8.1]
  def change
    add_column :characters, :provisional, :boolean, default: false, null: false
    add_column :weapons, :provisional, :boolean, default: false, null: false
    add_column :summons, :provisional, :boolean, default: false, null: false
  end
end
