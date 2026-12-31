# frozen_string_literal: true

require 'rails_helper'
require Rails.root.join('db/data/20261231100001_backfill_spark_last_drawn_at')

RSpec.describe BackfillSparkLastDrawnAt do
  subject(:migration) { described_class.new.tap { |m| m.verbose = false } }

  let(:user) { create(:user) }
  let(:made) { 5.days.ago.change(usec: 0) }
  let(:drawn) { 3.days.ago.change(usec: 0) }
  let(:read) { 1.day.ago.change(usec: 0) }

  def spark(draw_points: nil, **attrs)
    create(:saved_spark, user: user, game_spark_key: "legend:#{SecureRandom.hex(4)}", created_at: made, **attrs).tap do |row|
      next unless draw_points

      row.spark_draws.create!(points_after: draw_points, digest: 'a', draw_count: 10, items: [], observed_at: drawn)
    end
  end

  def dated(row)
    migration.up
    row.reload.last_drawn_at
  end

  it 'uses the last draw when the points have not changed since' do
    expect(dated(spark(draw_points: 10, game_points: 10, game_points_at: read))).to eq(drawn)
  end

  it 'uses the last reading when it shows later draws' do
    expect(dated(spark(draw_points: 122, game_points: 2, game_points_at: read))).to eq(read)
  end

  it 'uses the last draw when the reading has no time' do
    expect(dated(spark(draw_points: 10, game_points: 30))).to eq(drawn)
  end

  it 'falls back to when the spark was made, and leaves its lock_version' do
    row = spark(game_points: 7)
    expect(dated(row)).to eq(made)
    expect(row.lock_version).to eq(0)
  end

  it 'leaves a spark entered by hand alone' do
    expect(dated(create(:saved_spark, user: user))).to be_nil
  end
end
