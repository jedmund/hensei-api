# frozen_string_literal: true

module BannerHistory
  # The spark maker's pool and season for the main draw at a time or on a
  # day (GBF-330), from the banner that was running:
  #
  # 1. A live banner (GachaBanner, read from the game) is classified by its
  #    rates. A 6% SSR rate is a gala; the gala's own items (Legend- or
  #    Flash-only, without Premium) say which. A season with at least
  #    SEASON_ITEMS items only it offers is the season.
  # 2. Before live banners, the wiki's banner history gives the pool, and a
  #    seasonal banner's name ("Halloween 2014 - 2022") the season.
  # 3. Otherwise Premium, with no season.
  class Kind
    ZONE = ActiveSupport::TimeZone['Asia/Tokyo']
    PROMOTIONS = GranblueEnums::PROMOTIONS
    GALA_SSR_RATE = 0.05
    # Galas carry dozens of their own items, seasonal banners about twenty;
    # a stray limited item or two doesn't make a season
    SEASON_ITEMS = 5
    GALAS = { 'legend' => PROMOTIONS[:Legend], 'flash' => PROMOTIONS[:Flash] }.freeze
    SEASONS = {
      'valentines' => PROMOTIONS[:Valentine], 'summer' => PROMOTIONS[:Summer],
      'halloween' => PROMOTIONS[:Halloween], 'holiday' => PROMOTIONS[:Holiday],
      'formal' => PROMOTIONS[:Formal]
    }.freeze
    # Words in the wiki's seasonal banner names
    SEASON_NAMES = {
      'valentines' => /valentine|white day/i, 'summer' => /summer|yukata/i,
      'halloween' => /halloween/i, 'holiday' => /holiday|christmas/i, 'formal' => /formal/i
    }.freeze
    FALLBACK = { pool: 'premium', season: nil }.freeze

    class << self
      # The banner running at `time`
      def at(time)
        banner = GachaBanner.where(starts_at: ..time).where('ends_at > ?', time).order(starts_at: :desc).first
        return classify_live(banner) if banner

        history = HistoricalBanner.where(pool: %w[premium flash legend]).where(starts_at: ..time)
                                  .where('ends_at IS NULL OR ends_at > ?', time)
        pick(history.map { |row| classify_history(row) }) || FALLBACK
      end

      # A day in Japan: of the banners running that day, a gala first, since
      # that's where players spark; otherwise the one that started last
      def on_day(date)
        day = ZONE.parse(date.to_s).all_day
        live = GachaBanner.where(starts_at: ..day.end).where('ends_at > ?', day.begin).order(:starts_at).to_a
        kinds = if live.any?
                  live.map { |banner| classify_live(banner) }
                else
                  HistoricalBanner.on_day(date).where(pool: %w[premium flash legend]).order(:starts_at)
                                  .map { |row| classify_history(row) }
                end
        pick(kinds) || FALLBACK
      end

      def classify_live(banner)
        rate = banner.rarity_rates.dig('1', '3').to_f
        ids = banner.rates.where(tab: 1, rarity: 3).pluck(:reward_id)
        promotions = Weapon.where(granblue_id: ids).pluck(:promotions) +
                     Summon.where(granblue_id: ids).pluck(:promotions)
        only = ->(promotion) { promotions.count { |list| exclusive?(list, promotion) } }

        pool = 'premium'
        if rate >= GALA_SSR_RATE
          gala, count = GALAS.transform_values(&only).max_by(&:last)
          pool = gala if count.positive?
        end
        season, count = SEASONS.transform_values(&only).max_by(&:last)
        { pool: pool, season: count >= SEASON_ITEMS ? season : nil }
      end

      def classify_history(row)
        season = (SEASON_NAMES.find { |_, pattern| row.name.to_s.match?(pattern) }&.first if row.kind == 'seasonal')
        { pool: row.pool, season: season }
      end

      private

      # Offered by the promotion and not by the ordinary Premium pool
      def exclusive?(list, promotion)
        list = Array(list)
        list.include?(promotion) && list.exclude?(PROMOTIONS[:Premium])
      end

      # In start order: a gala if there is one, else the last
      def pick(kinds)
        kinds.reverse.find { |kind| kind[:pool] != 'premium' } || kinds.last
      end
    end
  end
end
