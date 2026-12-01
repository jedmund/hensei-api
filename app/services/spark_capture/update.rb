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
      fill_kind(spark, window, observed_at)
      spark.save!
    end

    # A spark that began as plain Premium, or without a season, takes the
    # banner's when it's known: live banner data arrives with the banner, and
    # the wiki's history catches up later. A pool or season already there
    # (the player's own, or one found earlier) stays.
    def fill_kind(spark, window, observed_at)
      return if window.classic? || window.collaboration
      return unless spark.pool == 'premium' || spark.season.nil?

      kind = window.kind_at(observed_at)
      spark.pool = kind[:pool] if spark.pool == 'premium'
      spark.season = kind[:season] if spark.season.nil? && kind[:season]
    end
  end
end
