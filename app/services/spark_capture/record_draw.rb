# frozen_string_literal: true

require 'digest'

module SparkCapture
  # Adds one captured draw to the player's spark for its window. The same draw
  # (same points after it, same items in order) adds nothing the second time,
  # so tabs, devices and queue resends can all send it.
  class RecordDraw
    class Invalid < StandardError; end

    SSR = 4
    MAX_ITEMS = 10
    ITEM_ID = /\A[12]\d{9}\z/

    def initialize(user:, window:, points:, count:, items:, observed_at:)
      @user = user
      @window = window
      @points = integer(points, 'points', 0..SavedSpark::MAX_DRAWS)
      @count = integer(count, 'count', 1..MAX_ITEMS)
      @items = parse_items(items)
      @observed_at = observed_at
    end

    # The spark, with the draw added unless it was already there
    def call
      spark = SparkFor.call(@user, @window, observed_at: @observed_at, draws: @points)
      spark.with_lock do
        next if spark.spark_draws.exists?(points_after: @points, digest: digest)

        spark.spark_draws.create!(points_after: @points, digest: digest, draw_count: @count,
                                  items: @items, observed_at: @observed_at)
        place_items(spark)
        Update.apply(spark, @window, points: @points, observed_at: @observed_at, recorded: @count)
      end
      spark
    end

    private

    # The ordered items, so two different draws at the same points (a free
    # draw that earns none) stay apart
    def digest
      @digest ||= Digest::SHA256.hexdigest(@items.map { |item| "#{item['type']}:#{item['id']}" }.join(','))
    end

    # SSRs onto the board as the spark maker places them: a character weapon
    # for a character the player didn't have under New characters, one that
    # became a Gold Moon (the game's moon flag) or repeats one already there
    # under Gold Moons, summons under Summons. Weapons that recruit no one
    # aren't on the board.
    def place_items(spark)
      ssrs = @items.select { |item| item['rarity'] == SSR }
      recruits = Weapon.where(granblue_id: ssrs.pluck('id')).pluck(:granblue_id, :recruits).to_h
      ssrs.each do |item|
        column = column_for(item, spark, recruits)
        next if column.nil? || spark[column].size >= SavedSpark::MAX_PER_COLUMN

        spark[column] = spark[column] + [item['id']]
      end
    end

    def column_for(item, spark, recruits)
      id = item['id']
      return (id.start_with?('2') ? 'summons' : nil) if item['type'] == 'summon'
      return unless id.start_with?('1')
      # A weapon we know that recruits no one; an unknown one is kept, since
      # the catalogue may not have a new release yet
      return if recruits.key?(id) && recruits[id].blank?
      return 'moons' if item['moon'] || spark.characters.include?(id)

      'characters'
    end

    def parse_items(items)
      raise Invalid, 'items must be a list' unless items.is_a?(Array)
      raise Invalid, "a draw has at most #{MAX_ITEMS} items" if items.size > MAX_ITEMS

      items.map do |item|
        raise Invalid, 'each item needs an id, type and rarity' unless item.respond_to?(:to_h)

        hash = item.to_h.transform_keys(&:to_s)
        id = hash['id'].to_s
        raise Invalid, 'an item id is not a game id' unless id.match?(ITEM_ID)

        type = hash['type'].to_s
        raise Invalid, 'an item type must be weapon or summon' unless %w[weapon summon].include?(type)

        { 'id' => id, 'type' => type, 'rarity' => integer(hash['rarity'], 'rarity', 1..4),
          'moon' => ActiveModel::Type::Boolean.new.cast(hash['moon']) || false }
      end
    end

    def integer(value, name, range)
      number = Integer(value.to_s, 10)
      raise Invalid, "#{name} is out of range" unless range.cover?(number)

      number
    rescue ArgumentError
      raise Invalid, "#{name} must be a whole number"
    end
  end
end
