# frozen_string_literal: true

module SparkCapture
  # The game's spark window a draw or a points reading belongs to: the
  # response's `ceiling`, read by the extension. Draws in one window add to one
  # saved spark.
  #
  # Premium, Flash Gala and Legend Festival share the `legend` gacha; Classic
  # has its own per series (`classic_series_id`, a year long).
  class Window
    class Invalid < StandardError; end

    ZONE = ActiveSupport::TimeZone['Asia/Tokyo']
    GACHA = /\A[a-z_]{1,32}\z/
    # The Classic pools by the game's series number (classic_display_num)
    CLASSIC_POOLS = { '1' => 'classic', '2' => 'classic_ii', '3' => 'classic_iii' }.freeze

    attr_reader :gacha, :starts_at, :ends_at, :series_id, :series_number, :collaboration

    # The game writes times in JST as "2026/11/30 12:00"
    def self.parse_time(value)
      text = value.to_s
      raise Invalid, 'window times must be YYYY/M/D HH:MM' unless text.match?(%r{\A\d{4}/\d{1,2}/\d{1,2} \d{1,2}:\d{2}\z})

      ZONE.strptime(text, '%Y/%m/%d %H:%M')
    rescue ArgumentError
      raise Invalid, 'window times must be real times'
    end

    def initialize(gacha:, starts:, ends:, series_id: nil, series_number: nil, collaboration: false)
      @gacha = gacha.to_s
      raise Invalid, 'gacha is not a known kind' unless @gacha.match?(GACHA)

      @starts_at = self.class.parse_time(starts)
      @ends_at = self.class.parse_time(ends)
      raise Invalid, 'window ends before it starts' if @ends_at <= @starts_at

      @series_id = series_id.presence&.to_s
      raise Invalid, 'series_id must be a number' if @series_id && !@series_id.match?(/\A\d{1,12}\z/)

      @series_number = series_number.presence&.to_s
      @collaboration = ActiveModel::Type::Boolean.new.cast(collaboration) || false
    end

    # Keyed on the start, not the end: the game extends windows for maintenance
    def key
      parts = [gacha, series_id, starts_at.utc.iso8601].compact
      parts.join(':')
    end

    def classic?
      gacha == 'classic'
    end

    # The spark maker's pool for a draw at `time`. Premium, Flash Gala and
    # Legend Festival look alike in the game's responses, so the gala comes
    # from banner history; it may not have been imported yet, so this is asked
    # again on every draw while the spark is in progress.
    def pool_at(time)
      return CLASSIC_POOLS[series_number] if classic?
      return 'collab' if collaboration

      gala = HistoricalBanner.on_day(time.in_time_zone(ZONE).to_date)
                             .where(pool: %w[flash legend])
                             .where(starts_at: ..time)
                             .order(starts_at: :desc)
                             .pick(:pool)
      gala || 'premium'
    end

    # The collab running at `time`, for a Collab-pool spark
    def collab_event_at(time)
      return unless collaboration

      Event.collab.approved.where(starts_at: ..time).where('ends_at IS NULL OR ends_at >= ?', time)
           .order(starts_at: :desc).first
    end
  end
end
