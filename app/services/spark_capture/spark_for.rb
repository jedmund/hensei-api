# frozen_string_literal: true

module SparkCapture
  # The player's saved spark for a spark window, made the first time a draw or
  # a points reading arrives for it
  module SparkFor
    module_function

    def call(user, window, observed_at:, draws:)
      user.saved_sparks.find_by(game_spark_key: window.key) || build(user, window, observed_at, draws)
    rescue ActiveRecord::RecordNotUnique
      # Another request made it first
      user.saved_sparks.find_by!(game_spark_key: window.key)
    end

    def build(user, window, observed_at, draws)
      kind = window.kind_at(observed_at)
      user.saved_sparks.create!(
        game_spark_key: window.key,
        game_spark_ends_at: window.ends_at,
        # A Premium-type window is the banner's own; Classic runs a year, so
        # its spark is dated by its first draw
        spark_date: (window.classic? ? observed_at : window.starts_at).in_time_zone(Window::ZONE).to_date,
        pool: kind[:pool],
        season: kind[:season],
        collab_event: window.collab_event_at(observed_at),
        draws: draws.clamp(1, SavedSpark::MAX_DRAWS)
      )
    end
  end
end
