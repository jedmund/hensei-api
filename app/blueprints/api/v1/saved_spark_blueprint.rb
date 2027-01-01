# frozen_string_literal: true

module Api
  module V1
    # A saved spark, shaped like the spark maker's Spark (spark.ts) plus its
    # date. spark_date is a plain YYYY-MM-DD day, with no time zone.
    class SavedSparkBlueprint < ApiBlueprint
      field :spark_date do |spark|
        spark.spark_date&.iso8601
      end

      # When and on what day the player last drew; the list's order. The time
      # is null for a spark entered by hand, whose day is its spark_date.
      field :last_drawn_at
      field :last_drawn_on do |spark|
        spark.last_drawn_on&.iso8601
      end

      fields :draws, :pool, :season, :collab_event_id, :characters, :moons, :summons

      field :sparked_marks, &:sparked_marks

      # The first mark, for clients that know only one (until hensei-web reads
      # sparked_marks)
      field :sparked, &:sparked

      # A spark the extension builds from the player's draws: whether its spark
      # window is still open, when it ends, and how many draws have no items
      field :in_progress, &:in_progress?
      field :ends_at, &:game_spark_ends_at
      fields :game_points, :missing_draws, :lock_version

      fields :created_at, :updated_at
    end
  end
end
