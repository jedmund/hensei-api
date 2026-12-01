# frozen_string_literal: true

module SparkCapture
  # What a draw or a points reading changes on a spark, under its row lock
  module Update
    module_function

    # Draws never go down: the points drop after a spark exchange, and a
    # queued reading can arrive after newer ones
    def apply(spark, window, points:, observed_at:, recorded: 0)
      spark.recorded_draws += recorded
      spark.draws = [spark.draws, spark.recorded_draws, points].max.clamp(1, SavedSpark::MAX_DRAWS)
      spark.game_points = points unless spark.spark_draws.exists?(['observed_at > ?', observed_at])
      spark.game_spark_ends_at = window.ends_at
      # Banner history may have caught up with the gala since the spark began
      spark.pool = window.pool_at(observed_at) if spark.pool == 'premium' && !window.classic?
      spark.save!
    end
  end
end
