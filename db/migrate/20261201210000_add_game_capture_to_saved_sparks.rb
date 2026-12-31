# frozen_string_literal: true

# Sparks the extension builds from the player's draws (GBF-329): one per player
# and spark window, with each captured draw kept once.
class AddGameCaptureToSavedSparks < ActiveRecord::Migration[8.1]
  def change
    change_table :saved_sparks, bulk: true do |t|
      # The game's spark window, e.g. "legend:2026-11-30T03:00:00Z"; null for
      # sparks made by hand
      t.string :game_spark_key
      # When the window ends; the game can extend it, so it isn't in the key
      t.datetime :game_spark_ends_at
      # The game's spark points, as last seen
      t.integer :game_points
      # Draws whose items were captured; the rest of draws have no items
      t.integer :recorded_draws, null: false, default: 0
      # Guards the spark maker's whole-list saves against draws added meanwhile
      t.integer :lock_version, null: false, default: 0
    end
    add_index :saved_sparks, %i[user_id game_spark_key], unique: true, where: 'game_spark_key IS NOT NULL'

    create_table :spark_draws, id: :uuid do |t|
      t.references :saved_spark, type: :uuid, null: false, foreign_key: { on_delete: :cascade }, index: false
      # Spark points after the draw, and a digest of what it drew: the same
      # draw seen twice (two tabs, two devices, a resend) matches both
      t.integer :points_after, null: false
      t.string :digest, null: false
      t.integer :draw_count, null: false
      t.jsonb :items, null: false, default: []
      t.datetime :observed_at, null: false
      t.timestamps
    end
    add_index :spark_draws, %i[saved_spark_id points_after digest], unique: true, name: 'index_spark_draws_on_draw'
  end
end
