# frozen_string_literal: true

module GachaSimulation
  # The pools (promotions) of a unit new on a Premium-type banner. Ordinary items are
  # in every pool but Classic's; seasonal, Grand and zodiac items only in their own.
  # New Year items go with the zodiacs, in Legend.
  # Empty when the game's data doesn't settle it, for an editor to fill in.
  module UnitPools
    POOLS = GranblueEnums::PROMOTIONS
    ORDINARY = POOLS.except(:Classic, :ClassicII, :ClassicIII).values.freeze
    # Words in the rates' season label. Only "(Holiday)" has been seen so far
    SEASON_LABELS = { /holiday/i => :Holiday, /valentine/i => :Valentine, /summer|yukata/i => :Summer,
                      /halloween/i => :Halloween, /formal/i => :Formal, /new year|zodiac/i => :Legend }.freeze
    # Character series with a pool of their own (GameDataImport::CHARACTER_SERIES_SLUGS)
    SEASONS = { 'summer' => :Summer, 'yukata' => :Summer, 'valentine' => :Valentine, 'halloween' => :Halloween,
                'holiday' => :Holiday, 'formal' => :Formal }.freeze
    GALAS = %i[Flash Legend].freeze

    module_function

    # @param rate [GachaBannerRate] the item's row on the banner
    # @param series [Array<String>] series slugs of the item, and of the character it recruits
    # @param character_known [Boolean] false for a character weapon still waiting for its character:
    #   it could be a zodiac, which only the character's page says
    def call(rate, series:, character_known: true)
      season = SEASONS.values_at(*series).compact.first
      return [POOLS.fetch(season)] if season
      return labeled(rate.season) if rate.season
      return gala(rate.gacha_banner) if series.include?('grand')
      return [POOLS.fetch(:Legend)] if series.include?('zodiac')
      return [] if series.include?('collab') || !character_known

      ORDINARY
    end

    def labeled(label)
      season = SEASON_LABELS.find { |pattern, _| label.match?(pattern) }&.last
      season ? [POOLS.fetch(season)] : []
    end

    # The rates don't name the gala, but the Grands already on the banner do: a Flash
    # Gala has only Flash ones, a Legend Festival only Legend ones. Not the date: most
    # Flash Galas are mid-month, but there's one every December 28.
    def gala(banner)
      grands = Weapon.joins(:weapon_series).where(weapon_series: { slug: 'grand' }, granblue_id: banner.rates.where(tab: 1).select(:reward_id))
      found = GALAS.map { |pool| [POOLS.fetch(pool)] }.select { |pools| grands.exists?(promotions: pools) }
      found.one? ? found.first : []
    end
  end
end
