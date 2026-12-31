# frozen_string_literal: true

# A spark a user saved from the spark maker (hensei-svelte's
# features/spark/spark.ts): three ordered lists of catalogue granblue_ids,
# which of them were sparked, and the draw count. The rules match spark.ts so a
# saved spark always loads back into the page unchanged.
class SavedSpark < ApplicationRecord
  COLUMNS = %w[characters moons summons].freeze
  # Character weapons start with 1, summons with 2
  ID_FORMATS = {
    'characters' => /\A1\d{9}\z/,
    'moons' => /\A1\d{9}\z/,
    'summons' => /\A2\d{9}\z/
  }.freeze
  # The spark maker's pools and seasons (features/spark/pools.ts)
  POOLS = %w[premium flash legend collab classic classic_ii classic_iii].freeze
  SEASONS = %w[valentines summer halloween holiday formal].freeze
  # Pools that never run a seasonal version
  SEASONLESS_POOLS = %w[collab classic classic_ii classic_iii].freeze
  # The day each Classic pool opened (CLASSIC_OPENED in pools.ts); before it,
  # its items were in the Premium pool
  POOL_OPENED = {
    'classic' => Date.new(2022, 3, 10),
    'classic_ii' => Date.new(2024, 3, 10),
    'classic_iii' => Date.new(2026, 3, 10)
  }.freeze
  MAX_PER_COLUMN = 60
  # A spark is 300 draws: one sparked item per 300 (DRAWS_PER_SPARK in spark.ts)
  DRAWS_PER_SPARK = 300
  # Replaced by sparked_marks; dropped in a later migration
  self.ignored_columns += %w[sparked_column sparked_index]
  MAX_DRAWS = 99_999
  # Granblue Fantasy's release; earlier dates are typos
  EARLIEST_DATE = Date.new(2014, 3, 10)

  belongs_to :user
  # The collab a Collab-pool spark was drawn on
  belongs_to :collab_event, class_name: 'Event', optional: true, inverse_of: :collab_sparks
  # Draws the extension captured, for a spark it builds (GBF-329)
  has_many :spark_draws, dependent: :delete_all

  validates :spark_date, presence: true
  validates :draws, numericality: { only_integer: true, greater_than: 0, less_than_or_equal_to: MAX_DRAWS }
  validates :pool, inclusion: { in: POOLS }, allow_nil: true
  validates :season, inclusion: { in: SEASONS }, allow_nil: true
  validate :season_fits_pool
  validate :collab_event_fits_pool
  validate :pool_open_on_spark_date
  validate :spark_date_in_range
  validate :items_valid
  validate :sparked_marks_valid

  # The day last drawn on, as #last_drawn_on has it
  LAST_DRAWN_ON_SQL = <<~SQL.squish
    COALESCE((saved_sparks.last_drawn_at AT TIME ZONE 'UTC' AT TIME ZONE 'Asia/Tokyo')::date, saved_sparks.spark_date)
  SQL

  # By the day last drawn on, then by when it was drawn on or saved that day.
  # The spark maker sorts its loaded rows the same way (bySparkDate in
  # hensei-svelte).
  scope :newest_first, lambda {
    order(Arel.sql("#{LAST_DRAWN_ON_SQL} DESC"))
      .order(Arel.sql('COALESCE(saved_sparks.last_drawn_at, saved_sparks.created_at) DESC'))
      .order(id: :desc)
  }

  # The day last drawn on, in the game's time. A spark entered by hand has
  # only the date the player gave it.
  def last_drawn_on
    last_drawn_at&.in_time_zone(SparkCapture::Window::ZONE)&.to_date || spark_date
  end

  # A spark the extension is building, whose spark window hasn't ended
  def in_progress?
    game_spark_ends_at.present? && game_spark_ends_at.future?
  end

  # Draws counted from the game's spark points whose items weren't captured
  def missing_draws
    return 0 if game_spark_key.nil?

    [draws - recorded_draws, 0].max
  end

  # The sparked items as [{ 'column' =>, 'index' => }], in column order then
  # by index, each once
  def sparked_marks=(marks)
    list = marks.is_a?(Array) ? marks.map { |mark| normalize_mark(mark) } : marks
    super(list.is_a?(Array) ? list.uniq.sort_by { |mark| mark_order(mark) } : list)
  end

  # The first mark, for clients that know only one
  def sparked
    sparked_marks.first
  end

  private

  # A day of slack: the client's today can be ahead of the server's in UTC+ zones
  def spark_date_in_range
    return if spark_date.nil?

    errors.add(:spark_date, 'cannot be in the future') if spark_date > Date.current + 1
    errors.add(:spark_date, 'is too early') if spark_date < EARLIEST_DATE
  end

  def season_fits_pool
    errors.add(:season, 'is not offered on that pool') if season && SEASONLESS_POOLS.include?(pool)
  end

  # Only a Collab-pool spark names a collab, and it must be a collab event
  def collab_event_fits_pool
    return if collab_event_id.nil?
    return errors.add(:collab_event_id, 'is only offered on the Collab pool') unless pool == 'collab'

    errors.add(:collab_event_id, 'must be a collab event') unless collab_event&.collab?
  end

  def pool_open_on_spark_date
    opened = POOL_OPENED[pool]
    return if opened.nil? || spark_date.nil? || spark_date >= opened

    errors.add(:pool, 'had not opened by the spark date')
  end

  def items_valid
    COLUMNS.each do |column|
      ids = self[column]
      next errors.add(column, 'must be a list') unless ids.is_a?(Array)

      errors.add(column, "can hold at most #{MAX_PER_COLUMN} items") if ids.size > MAX_PER_COLUMN
      errors.add(column, 'contains an invalid id') unless ids.all? { |id| ID_FORMATS[column].match?(id.to_s) }
    end
  end

  def sparked_marks_valid
    return errors.add(:sparked, 'must be a list') unless sparked_marks.is_a?(Array)

    allowed = draws.is_a?(Integer) ? draws / DRAWS_PER_SPARK : 0
    errors.add(:sparked, "allows one item per #{DRAWS_PER_SPARK} draws") if sparked_marks.size > allowed

    sparked_marks.each do |mark|
      column = mark.is_a?(Hash) ? mark['column'] : nil
      index = mark.is_a?(Hash) ? mark['index'] : nil
      next errors.add(:sparked, 'needs a known column') unless COLUMNS.include?(column)

      list = self[column]
      next if index.is_a?(Integer) && list.is_a?(Array) && index.between?(0, list.size - 1)

      errors.add(:sparked, 'must point at an item in its column')
    end
  end

  # { column:, index: } with string or symbol keys, and the index as an
  # integer when it's one; anything else is kept as it came, to fail validation
  def normalize_mark(mark)
    return mark unless mark.respond_to?(:to_h)

    hash = mark.to_h.transform_keys(&:to_s)
    index = hash['index']
    index = index.to_i if index.is_a?(String) && index.match?(/\A\d+\z/)
    { 'column' => hash['column'], 'index' => index }
  end

  def mark_order(mark)
    [COLUMNS.index(mark['column']) || COLUMNS.size, mark['index'].is_a?(Integer) ? mark['index'] : 0]
  end
end
