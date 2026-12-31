# frozen_string_literal: true

module SparkCapture
  # The game's spark points, read from the gacha page without a draw. Draws
  # made where the extension couldn't see them (a phone, another browser)
  # raise the spark's draw count; their items stay missing for the player to
  # add.
  class SyncPoints
    def initialize(user:, window:, points:, observed_at:)
      @user = user
      @window = window
      @points = Integer(points.to_s, 10)
      raise RecordDraw::Invalid, 'points is out of range' unless (0..SavedSpark::MAX_DRAWS).cover?(@points)

      @observed_at = observed_at
    rescue ArgumentError
      raise RecordDraw::Invalid, 'points must be a whole number'
    end

    # The spark, or nil when there is none and no points to start one
    def call
      spark = @user.saved_sparks.find_by(game_spark_key: @window.key)
      return if spark.nil? && @points.zero?

      spark ||= SparkFor.call(@user, @window, observed_at: @observed_at, draws: @points)
      spark.with_lock { Update.apply(spark, @window, points: @points, observed_at: @observed_at) }
      spark
    end
  end
end
