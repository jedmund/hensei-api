# frozen_string_literal: true

require 'digest'
module GachaSimulation
  class Catalogue
    LOCK = Mutex.new
    class << self
      def snapshot
        LOCK.synchronize do
          now = Time.now.to_i
          # A curator's refresh (Refresh.request!) changes the epoch
          epoch = Refresh.catalogue_epoch
          fresh = epoch.nil? || epoch == @epoch
          return @snapshot if @snapshot && fresh && now - @snapshot['loaded_at'] < 900

          begin
            items = load_items.sort_by { |item| item['identity'] }
            raise Unavailable, 'Empty catalogue' if items.empty?

            @snapshot = deep_freeze({ 'items' => items, 'loaded_at' => now,
                                      'fingerprint' => Digest::SHA256.hexdigest(JSON.generate(items)) })
            @epoch = epoch unless epoch.nil?
            @snapshot
          rescue StandardError => e
            Rails.logger.warn("gacha catalogue refresh failed: #{e.class}")
            raise Unavailable, 'Catalogue temporarily unavailable' unless @snapshot && now - @snapshot['loaded_at'] <= 3600

            @snapshot
          end
        end
      end

      def deep_freeze(value)
        case value
        when Hash then value.each do |key, child|
          deep_freeze(key)
          deep_freeze(child)
        end
        when Array then value.each { |child| deep_freeze(child) }
        end
        value.freeze
      end

      # The recruited character, with the season and series its tags show; its
      # id lets a client add it to a collection
      def recruit(character)
        series = character.ordered_series_records.map do |record|
          { 'id' => record.id, 'slug' => record.slug, 'name' => { 'en' => record.name_en, 'ja' => record.name_jp } }
        end
        { 'id' => character.id, 'granblue_id' => character.granblue_id, 'en' => character.name_en, 'ja' => character.name_jp,
          'season' => character.season, 'series' => series.presence || character.series }
      end

      # The collab whose gacha draws a collab-only weapon, so the spark maker
      # can offer one collab's items at a time
      def collab(event)
        { 'id' => event.id, 'name' => { 'en' => event.name_en, 'ja' => event.name_jp },
          'starts_at' => event.starts_at&.iso8601 }
      end

      def load_items
        ApplicationRecord.transaction(isolation: :repeatable_read) do
          # Style Shift rows share their base character's granblue_id; the weapon
          # recruits the base character
          characters = Character.where(style_swap: false).includes(:character_series_records).group_by(&:granblue_id)
          collabs = Event.collab.approved.index_by(&:id)
          [Weapon, Summon].flat_map do |model|
            fields = %i[id granblue_id name_en name_jp rarity element promotions release_date]
            fields += %i[recruits collab_event_id] if model == Weapon
            model.where(rarity: [1, 2, 3]).pluck(*fields).map do |row|
              recruits = row[8]
              collab_id = row[9]
              matches = characters[recruits] || []
              item(model, row).merge('recruits' => (recruit(matches.first) if matches.size == 1),
                                     'collab' => (collab(collabs[collab_id]) if collabs[collab_id]))
            end
          end
        end
      end

      # An item's own fields, from its plucked row
      def item(model, row)
        id, game_id, en, jp, rarity, element, promotions, release_date, recruits = row
        category = if model == Summon then 'summon'
                   elsif recruits.present? then 'characterWeapon'
                   else 'weapon'
                   end
        { 'identity' => "#{model.name}:#{id}", 'drawable_type' => model.name, 'drawable_id' => id,
          'granblue_id' => game_id, 'name' => { 'en' => en, 'ja' => jp }, 'rarity' => rarity,
          'element' => element, 'promotions' => (promotions || []).sort, 'release_date' => release_date&.iso8601,
          'category' => category }
      end
    end
  end
end
