# frozen_string_literal: true

# Sparks the extension built before exchanges were counted lost a draw known
# only from the spark points once the player exchanged: the points fell back
# to 0 and the count fell back to the captured draws. Their captured draws
# show each exchange, where the points fall below the draw before, so
# this counts those and raises the draw count to match. Draws never go down.
class CountSparkExchanges < ActiveRecord::Migration[8.1]
  def up
    repaired = 0
    SavedSpark.where.not(game_spark_key: nil).where(exchanged_points: 0).find_each do |spark|
      draws = spark.spark_draws.order(:observed_at, :created_at).pluck(:points_after, :observed_at)
      next if draws.empty?

      # The last reading of the points may be newer than the last draw
      last_points, observed_at = draws.last
      points = spark.game_points || last_points
      steps = draws.map(&:first) + [points]
      exchanges = steps.each_cons(2).count { |before, after| after < before }
      exchanged = exchanges * SavedSpark::DRAWS_PER_SPARK
      # Counts only: an older spark that no longer passes a newer validation
      # still gets them, and its lock_version stays, so an open spark maker
      # page doesn't conflict
      spark.update_columns( # rubocop:disable Rails/SkipsModelValidations
        exchanged_points: exchanged, game_points: points, game_points_at: observed_at,
        draws: [spark.draws, exchanged + points].max.clamp(1, SavedSpark::MAX_DRAWS)
      )
      repaired += 1 if exchanges.positive?
    end
    say "Sparks with exchanges counted: #{repaired}"
  end

  def down
    raise ActiveRecord::IrreversibleMigration
  end
end
