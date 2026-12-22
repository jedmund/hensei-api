# frozen_string_literal: true

require 'rails_helper'
require Rails.root.join('db/data/20261221060001_count_spark_exchanges')

RSpec.describe CountSparkExchanges do
  subject(:migration) { described_class.new }

  let(:user) { create(:user) }

  def spark_with(points, draws:, recorded:, game_points: points.last)
    spark = SavedSpark.create!(user: user, spark_date: Date.current, draws: draws, game_spark_key: "legend:#{SecureRandom.hex(4)}",
                               game_points: game_points, recorded_draws: recorded)
    points.each_with_index do |after, index|
      spark.spark_draws.create!(points_after: after, digest: "d#{index}", draw_count: 10, items: [],
                                observed_at: (points.size - index).minutes.ago)
    end
    spark
  end

  it 'counts the exchanges in a spark built before them and restores the draw it lost' do
    spark = spark_with([290, 299, 10, 20, 30], draws: 329, recorded: 329)

    migration.up

    expect(spark.reload).to have_attributes(draws: 330, exchanged_points: 300, game_points: 30)
    expect(spark.game_points_at).to be_present
  end

  it 'leaves a spark without an exchange, a hand-made spark and the draws alone' do
    drawing = spark_with([10, 20], draws: 25, recorded: 20)
    by_hand = SavedSpark.create!(user: user, spark_date: Date.current, draws: 120)

    migration.up

    expect(drawing.reload).to have_attributes(draws: 25, exchanged_points: 0, game_points: 20)
    expect(by_hand.reload).to have_attributes(draws: 120, exchanged_points: 0, game_points_at: nil)
  end
end
