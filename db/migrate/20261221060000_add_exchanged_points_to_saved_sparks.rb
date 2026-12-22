# frozen_string_literal: true

# The game takes 300 spark points at each exchange, and makes the player
# exchange before drawing past 300, so a window's draws are its exchanges'
# points plus the points shown now. Keeping both lets a draw known only from the
# points (one the extension didn't see) stay counted after an exchange.
class AddExchangedPointsToSavedSparks < ActiveRecord::Migration[8.1]
  def change
    change_table :saved_sparks, bulk: true do |t|
      # The points the player's exchanges in this window took
      t.integer :exchanged_points, null: false, default: 0
      # When game_points was read, so an older reading arriving late isn't
      # taken for an exchange
      t.datetime :game_points_at
    end
  end
end
