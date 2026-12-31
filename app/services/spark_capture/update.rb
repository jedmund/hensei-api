# frozen_string_literal: true

module SparkCapture
  # What a draw or a points reading changes on a spark, under its row lock
  module Update
    module_function

    # Draws never go down. The window's draws are at least those captured,
    # and at least the points its exchanges took plus the points now: a draw
    # known only from the points stays counted after an exchange.
    def apply(spark, window, points:, observed_at:, recorded: 0)
      spark.recorded_draws += recorded
      date_draw(spark, observed_at) if recorded.positive? || drew?(spark, points, observed_at)
      read_points(spark, points, observed_at)
      counted = spark.exchanged_points + spark.game_points.to_i
      spark.draws = [spark.draws, spark.recorded_draws, counted].max.clamp(1, SavedSpark::MAX_DRAWS)
      spark.game_spark_ends_at = window.ends_at
      fill_kind(spark, window, observed_at)
      spark.save!
    end

    # Whether a reading shows draws (or an exchange) the extension didn't see:
    # points that differ from the last ones. It's when they were noticed.
    def drew?(spark, points, observed_at)
      points != spark.game_points && newest?(spark, observed_at)
    end

    # A queued draw can arrive after newer ones
    def date_draw(spark, observed_at)
      spark.last_drawn_at = [spark.last_drawn_at, observed_at].compact.max
    end

    # Keeps the newest reading of the game's points. They only fall at an
    # exchange, which takes a spark's worth: the game makes the player
    # exchange before drawing past it.
    def read_points(spark, points, observed_at)
      return unless newest?(spark, observed_at)

      spark.exchanged_points += SavedSpark::DRAWS_PER_SPARK if spark.game_points && points < spark.game_points
      spark.game_points = points
      spark.game_points_at = observed_at
    end

    # A queued reading can arrive after newer ones. A spark from before
    # game_points_at goes by its captured draws.
    def newest?(spark, observed_at)
      return observed_at >= spark.game_points_at if spark.game_points_at

      !spark.spark_draws.exists?(['observed_at > ?', observed_at])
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
