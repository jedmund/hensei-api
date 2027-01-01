# frozen_string_literal: true

module GachaSimulation
  # What a stored banner has that the catalogue doesn't, for the fetcher to read
  # from the game's Journal: the weapons and summons by id, and where to look for
  # the characters. The rates name a weapon's character without its id, so the
  # fetcher walks up from our highest character id of that rarity until the
  # weapons have theirs.
  module MissingUnits
    # Our rarities, as the first digits of a character's id
    CHARACTER_PREFIXES = { 3 => '3040', 2 => '3030', 1 => '3020' }.freeze
    CHARACTER_STEP = 1000

    module_function

    def call(banner)
      rates = banner.rates.where(tab: 1).pluck(:reward_id, :rarity, :category)
      ids = rates.map(&:first)
      missing = ids - Weapon.where(granblue_id: ids).pluck(:granblue_id) - Summon.where(granblue_id: ids).pluck(:granblue_id)
      summons, weapons = missing.sort.partition { |id| id.start_with?('2') }
      { 'weapons' => weapons, 'summons' => summons, 'characters' => character_walks(rates, weapons) }
    end

    # Only weapons this import added are waiting for a character; an older one
    # without a character is the catalogue's to fix.
    def character_walks(rates, missing)
      unlinked = missing + Weapon.where(granblue_id: rates.map(&:first), provisional: true, recruits: [nil, '']).pluck(:granblue_id)
      rates.select { |id, _, category| category == 'characterWeapon' && unlinked.include?(id) }
           .group_by { |_, rarity, _| rarity }
           .map { |rarity, rows| { 'next_id' => next_id(CHARACTER_PREFIXES.fetch(rarity)), 'count' => rows.size } }
    end

    def next_id(prefix)
      highest = Character.where('granblue_id ~ ?', "^#{prefix}[0-9]{3}000$").maximum(:granblue_id)
      ((highest || "#{prefix}000000").to_i + CHARACTER_STEP).to_s
    end
  end
end
