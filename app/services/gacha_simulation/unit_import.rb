# frozen_string_literal: true

module GachaSimulation
  # Adds a unit the current banner has and the catalogue doesn't, from its Journal
  # page (the game's /archive/{weapon,summon,npc}_detail). The row is provisional:
  # the page has no gender or second language, and its pools are worked out (UnitPools). Nothing already in the
  # catalogue is changed, except that a provisional weapon gets its character.
  #
  # Only units on the current banner are taken. A character counts when one of the
  # banner's weapons is waiting for a character of its name and element, so walking
  # the ids can't add an unreleased one. Its weapon's proficiency is no guide: about
  # a third of characters can't use the weapon that recruits them.
  class UnitImport
    KINDS = { 'weapon' => Weapon, 'summon' => Summon, 'character' => Character }.freeze
    IMAGE_JOBS = { 'weapon' => DownloadWeaponImagesJob, 'summon' => DownloadSummonImagesJob,
                   'character' => DownloadCharacterImagesJob }.freeze
    # A character's level cap before its FLB, by our rarities
    CHARACTER_BASE_LEVELS = { 3 => 80, 2 => 70, 1 => 60 }.freeze
    FLB_LEVEL = 150
    ULB_LEVEL = 200

    def self.call(kind, data)
      new(kind, data).call
    end

    def initialize(kind, data)
      raise ValidationError, 'Unknown kind' unless KINDS.key?(kind)
      raise ValidationError, 'Expected a Journal page' unless data.is_a?(Hash)

      @kind = kind
      @data = data
      @id = Granblue::GamePayload.granblue_id(data)
      raise ValidationError, 'Invalid id' unless @id.to_s.match?(/\A\d{10}\z/)
    end

    # @return [Hash] the unit's id, name and status: created, linked (a character we
    #   had, now on its weapon), exists, or ignored (not on the current banner)
    def call
      status = rate ? add : 'ignored'
      CacheEpoch.bump(Refresh::CATALOGUE_EPOCH) if %w[created linked].include?(status)
      { 'id' => @id, 'name' => @data['name'].to_s, 'status' => status }
    rescue ActiveRecord::RecordInvalid => e
      raise ValidationError, e.record.errors.full_messages.to_sentence
    rescue GameDataImport::Rejected, GameDataImport::StoreFailed => e
      raise ValidationError, e.message
    end

    private

    def add
      record = nil
      linked = false
      ApplicationRecord.transaction do
        record = create unless KINDS.fetch(@kind).exists?(granblue_id: @id)
        linked = @kind == 'character' && weapon_linked?
      end
      return linked ? 'linked' : 'exists' unless record

      IMAGE_JOBS.fetch(@kind).perform_later(record.id)
      'created'
    end

    def create
      record = KINDS.fetch(@kind).create!(attributes)
      GameDataImport.new(@kind.to_sym, @data, lang: language).call
      # The import above set the series on its own copy of the row
      record.reload.update!(promotions: item_pools(record)) unless @kind == 'character'
      record
    end

    def weapon_linked?
      weapon = waiting_weapons.find_by(granblue_id: rate.reward_id)
      return false unless weapon

      pools = UnitPools.call(rate, series: [weapon.series_slug, *character_series].compact)
      weapon.update!(recruits: @id, promotions: weapon.promotions.presence || pools)
    end

    # A character weapon's are settled once its character is known, unless it's
    # seasonal or a Grand
    def item_pools(record)
      UnitPools.call(rate, series: [record.series_slug].compact, character_known: rate.category != 'characterWeapon')
    end

    def character_series
      Array(@data['series_id']).filter_map { |id| GameDataImport::CHARACTER_SERIES_SLUGS[id.to_i] }
    end

    # The unit's row on the current banner; a character's is its weapon's
    def rate
      return @rate if defined?(@rate)

      rates = GachaBanner.current&.rates&.where(tab: 1)
      @rate = @kind == 'character' ? weapon_rate(rates) : rates&.find_by(reward_id: @id)
    end

    # The one weapon waiting for this character. Two that fit are left for an editor.
    def weapon_rate(rates)
      return if rates.nil? || @data['name'].blank?

      ids = rates.where(category: 'characterWeapon', character_name: @data['name']).pluck(:reward_id)
      fits = waiting_weapons.where(granblue_id: ids, element: @data['attribute'].to_i).pluck(:granblue_id)
      rates.find_by(reward_id: fits.first) if fits.one?
    end

    # Weapons this import added that have no character yet
    def waiting_weapons
      Weapon.where(provisional: true, recruits: [nil, ''])
    end

    def attributes
      shared = { granblue_id: @id, name_en: @data['name'], rarity: BannerImport::RARITIES[@data['rarity'].to_i],
                 element: @data['attribute'].to_i, release_date: release_date, provisional: true,
                 min_hp: number('default_hp'), min_atk: number('default_attack') }
      shared[:name_jp] = @data['name'] if language == 'jp'
      shared.merge(@kind == 'character' ? character_attributes(shared[:rarity]) : item_attributes)
    end

    # A rate-up we don't have is new with the banner; anything else missing could be older
    def release_date
      rate.gacha_banner.starts_at.in_time_zone(BannerImport::TOKYO).to_date if rate.rate_up
    end

    # The page's max stats are at its level cap, so they belong to that uncap's columns
    def item_attributes
      level = @data['max_level'].to_i
      tier = if level >= ULB_LEVEL then '_ulb'
             elsif level >= FLB_LEVEL then '_flb'
             end
      attributes = { max_level: level, flb: tier.present?, ulb: tier == '_ulb', **max_stats(tier) }
      attributes[:flb_date] = release_date if tier
      attributes[:ulb_date] = release_date if tier == '_ulb'
      return attributes unless @kind == 'weapon'

      skill_level = { '_flb' => 15, '_ulb' => 20 }.fetch(tier, 10)
      attributes.merge(proficiency: @data['kind'].to_i, max_skill_level: skill_level)
    end

    def character_attributes(rarity)
      flb = @data['max_level'].to_i > CHARACTER_BASE_LEVELS.fetch(rarity, 80)
      first, second = Array(@data['specialty_weapon']).filter_map { |kind| kind.presence&.to_i }
      { proficiency1: first, proficiency2: second, race1: number('tribe'), race2: number('tribe_2'),
        gender: GranblueEnums::GENDERS[:Unknown], season: character_season, character_id: character_numbers, flb: flb,
        flb_date: (release_date if flb), **max_stats(flb ? '_flb' : nil) }
    end

    def character_season
      season = UnitPools::SEASONS.values_at(*character_series).compact.first
      GranblueEnums::CHARACTER_SEASONS[season] if season
    end

    # The game's number for the person, shared by all of their versions
    def character_numbers
      list = @data['npc_id_list']
      list.is_a?(Hash) ? list.keys.grep(/\A\d+\z/).map(&:to_i) : []
    end

    def max_stats(tier)
      { "max_hp#{tier}": number('max_hp'), "max_atk#{tier}": number('max_attack') }
    end

    def number(key)
      @data[key].presence&.to_i
    end

    def language
      @language ||= Granblue::GamePayload.language(@data) ||
                    (@data['comment'].to_s.match?(Granblue::GamePayload::JAPANESE) ? 'jp' : 'en')
    end
  end
end
