# frozen_string_literal: true

class Character < ApplicationRecord
  include PgSearch::Model
  include HasSources

  # The fetched sources live in `sources` (D35).
  source_attribute :wiki_raw, fetched_at: :wiki_raw_fetched_at
  # Only div#body of the gbf-wiki.com page (Granblue::JpWikiPage.trim, done by the fetch).
  source_attribute :wiki_raw_jp, fetched_at: :wiki_raw_jp_fetched_at
  # Game payloads keep only character data (Granblue::GamePayload.sanitize), whoever writes them.
  source_attribute :game_raw_en, fetched_at: :game_raw_en_fetched_at, filter: Granblue::GamePayload.method(:sanitize)
  source_attribute :game_raw_jp, fetched_at: :game_raw_jp_fetched_at, filter: Granblue::GamePayload.method(:sanitize)
  # Curated Japanese skill text (D38): { "source" => …, "skills" => [{ kind, position, name_jp, … }] }.
  source_attribute :jp_skill_text

  # Stored in MediaWiki's canonical form (Granblue::WikiTitle); links encode it.
  normalizes :wiki_en, with: ->(title) { Granblue::WikiTitle.normalize(title) }
  # A plain gbf-wiki.com title (Granblue::JpWikiTitle): a pasted percent-encoded one is decoded.
  normalizes :wiki_ja, with: ->(title) { Granblue::JpWikiTitle.normalize(title) }
  # A path under kamigame.jp/グラブル/ (Granblue::KamigamePath): a pasted URL becomes its path.
  normalizes :kamigame, with: ->(path) { Granblue::KamigamePath.normalize(path) }

  has_many :character_series_memberships, dependent: :destroy

  # The Evoking Solomonis zone this Evoker's expeditions run in. Set by data
  # migration, by granblue_id; a character with a zone is a route-eligible Evoker.
  belongs_to :solomonis_zone, class_name: 'Raid', optional: true, inverse_of: :solomonis_evokers
  has_many :character_series_records, through: :character_series_memberships, source: :character_series
  has_many :character_skills, -> { order(:position) }, inverse_of: :character, dependent: :destroy
  # Characters sharing the granblue_id, a variant itself included, so a
  # restrict would block deleting any variant; the others are left as they are.
  has_many :style_swap_variants, -> { where(style_swap: true) },
           class_name: 'Character', primary_key: :granblue_id, foreign_key: :granblue_id,
           inverse_of: false, dependent: nil

  # Eager-load spec for the serialized skill graph (CharacterBlueprint :full
  # `skills` + `skill_links`). Preload this wherever :full is rendered to avoid
  # N+1s on character_skills / versions / effects / statuses / version links.
  SKILL_GRAPH_PRELOAD = {
    character_skills: { character_skill_versions: [{ skill_effects: :status }, :outgoing_links] }
  }.freeze

  multisearchable against: %i[name_en name_jp],
                  additional_attributes: lambda { |character|
                    {
                      name_en: character.name_en,
                      name_jp: character.name_jp,
                      granblue_id: character.granblue_id,
                      element: character.element
                    }
                  }

  pg_search_scope :en_search,
                  against: %i[name_en nicknames_en],
                  using: {
                    tsearch: {
                      prefix: true,
                      dictionary: 'simple'
                    },
                    trigram: {
                      threshold: 0.18
                    }
                  }

  pg_search_scope :ja_search,
                  against: %i[name_jp nicknames_jp],
                  using: {
                    tsearch: {
                      prefix: true,
                      dictionary: 'simple'
                    }
                  }

  AWAKENINGS = [
    { slug: 'character-balanced', name_en: 'Balanced', name_jp: 'バランス', order: 0 },
    { slug: 'character-atk', name_en: 'Attack', name_jp: '攻撃', order: 1 },
    { slug: 'character-def', name_en: 'Defense', name_jp: '防御', order: 2 },
    { slug: 'character-multi', name_en: 'Multiattack', name_jp: '連続攻撃', order: 3 }
  ].freeze

  # Validations
  before_validation :normalize_max_transcendence_stage

  # Skill build: a new character, or a change to anything its skills are built from
  # (CharacterSkills::Build::Fingerprint: its sources and ATTRIBUTES), queues
  # CharacterSkills::BuildJob. Covers every writer (controllers, the extractor import,
  # Dataminer, wiki fetch tasks): a save of the character, or a Source.put for it
  # (.source_changed). Bulk work can skip it with Character.without_skill_build { ... };
  # the deploy build picks those characters up.
  thread_cattr_accessor :skip_skill_build, instance_accessor: false
  after_save :capture_skill_build
  after_commit :enqueue_skill_build, on: %i[create update], if: :skill_inputs_changed?

  def self.without_skill_build
    previous = skip_skill_build
    self.skip_skill_build = true
    yield
  ensure
    self.skip_skill_build = previous
  end

  # Source hooks: a source written outside a save of the character (Source.put).
  def self.source_change_hook?(kind)
    !skip_skill_build && CharacterSkills::Build::Fingerprint::SOURCES.include?(kind)
  end

  def self.source_changed(character_id, _kind)
    return unless Source.exists?(owner_type: polymorphic_name, owner_id: character_id, kind: 'wiki_raw') ||
                  CharacterSkill.exists?(character_id: character_id)

    CharacterSkills::BuildJob.perform_later(character_id)
  end

  # The game's character ids are 10 digits; they also become image filenames.
  # A style shift shares its base character's id, so ids are unique per style.
  # Ten digits, plus an optional -N for units with switchable forms that share one game id
  # (Malinda's Attack/Balanced/Defense forms are 3030093000-1/-2/-3).
  GRANBLUE_ID_FORMAT = /\A\d{10}(?:-\d+)?\z/

  # Simple rules the admin schema publishes (GET /admin/characters/schema), so
  # the editor checks the same things before saving. Null (0) is the element
  # of element-changeable characters (Lyria, the MC). Every character has a
  # first proficiency; a missing second one is stored as nil or None (0).
  RARITY_VALUES = GranblueEnums::RARITIES
  ELEMENT_VALUES = GranblueEnums::ELEMENTS
  GENDER_VALUES = GranblueEnums::GENDERS
  RACE_VALUES = GranblueEnums::RACES
  PROFICIENCY_VALUES = GranblueEnums::PROFICIENCY.except(:None).freeze
  SECOND_PROFICIENCY_VALUES = GranblueEnums::PROFICIENCY
  STAT_COLUMNS = %i[min_hp max_hp max_hp_flb max_hp_ulb max_hp_transcendence
                    min_atk max_atk max_atk_flb max_atk_ulb max_atk_transcendence
                    base_da base_ta].freeze

  validates :granblue_id, presence: true, format: { with: GRANBLUE_ID_FORMAT },
                          uniqueness: { scope: :style_swap }
  validates :name_en, presence: true
  validates :rarity, inclusion: { in: RARITY_VALUES.values }
  validates :element, inclusion: { in: ELEMENT_VALUES.values }
  validates :gender, inclusion: { in: GENDER_VALUES.values }
  validates :proficiency1, inclusion: { in: PROFICIENCY_VALUES.values }
  validates :proficiency2, inclusion: { in: SECOND_PROFICIENCY_VALUES.values }, allow_nil: true
  validates :race1, :race2, inclusion: { in: RACE_VALUES.values }, allow_nil: true
  validates(*STAT_COLUMNS, numericality: { only_integer: true, greater_than_or_equal_to: 0 }, allow_nil: true)
  validates :ougi_ratio, :ougi_ratio_flb, numericality: { greater_than_or_equal_to: 0 }, allow_nil: true

  validates :season,
            numericality: { only_integer: true },
            inclusion: { in: GranblueEnums::CHARACTER_SEASONS.values },
            allow_nil: true

  validates :max_transcendence_stage,
            numericality: { only_integer: true },
            inclusion: { in: 0..5 }

  validate :validate_series_values
  validate :validate_uncap_capabilities

  # Scopes
  scope :solomonis_route_evokers, -> { where.not(solomonis_zone_id: nil) }
  scope :by_season, ->(season) { where(season: season) }
  # A subquery rather than join + DISTINCT: DISTINCT can't be combined with the
  # pg_search rank ORDER BY, so a text search with a series filter raised.
  scope :by_series, lambda { |series_ids|
    where(id: CharacterSeriesMembership.where(character_series_id: series_ids).select(:character_id))
  }
  scope :seasonal, -> { where.not(season: [nil, GranblueEnums::CHARACTER_SEASONS[:Standard]]) }
  scope :style_swap_variants, -> { where(style_swap: true) }
  scope :base_characters, -> { where(style_swap: false) }

  # An Evoker that can be an Evoking Solomonis party's route Evoker.
  def solomonis_route_eligible?
    solomonis_zone_id.present?
  end

  def display_resource(character)
    character.name_en
  end

  # Helper methods
  def seasonal?
    season.present? && season != GranblueEnums::CHARACTER_SEASONS[:Standard]
  end

  def season_name
    return nil if season.nil?

    GranblueEnums::CHARACTER_SEASONS.key(season)&.to_s
  end

  def max_uncap_level
    if special?
      return 5 if ulb?
      return 4 if flb?

      3
    else
      return 6 if transcendence?
      return 5 if flb?

      4
    end
  end

  # Returns character_series_records sorted by `order`, reusing the loaded
  # association when preloaded. Both the `series` and `series_names` blueprint
  # fields read through here so a single query (or cache hit) feeds both.
  def ordered_series_records
    if character_series_records.loaded?
      character_series_records.sort_by(&:order)
    else
      character_series_records.ordered.to_a
    end
  end

  def series_names
    records = ordered_series_records
    return records.map(&:name_en) if records.any?
    return [] if series.blank?

    # Legacy fallback for rows that haven't been migrated to the lookup table.
    series.filter_map { |s| GranblueEnums::CHARACTER_SERIES.key(s)&.to_s }
  end

  def series_objects
    character_series_records.ordered
  end

  def series_slugs
    character_series_records.pluck(:slug)
  end

  # Style swap helpers — derived from shared granblue_id
  def base_character
    return nil unless style_swap? && granblue_id.present?

    Character.where(granblue_id: granblue_id, style_swap: false).first
  end

  def style_swaps
    return Character.none if style_swap? || granblue_id.blank?

    Character.where(granblue_id: granblue_id, style_swap: true).where.not(id: id)
  end

  # Mapping from legacy integer values to slugs
  LEGACY_SERIES_TO_SLUG = {
    1 => 'grand',
    2 => 'zodiac',
    3 => 'promo',
    4 => 'collab',
    5 => 'eternal',
    6 => 'evoker',
    7 => 'saint',
    8 => 'fantasy',
    9 => 'summer',
    10 => 'yukata',
    11 => 'valentine',
    12 => 'halloween',
    13 => 'formal',
    14 => 'holiday',
    15 => 'event'
  }.freeze

  # Virtual attribute to set character_series by array of IDs, slugs, or legacy integers.
  # Performs a full sync: removes memberships not in the new list, adds new ones.
  def series=(values)
    if values.blank?
      character_series_memberships.destroy_all if persisted?
      return
    end

    values = Array(values)

    # Resolve all values to CharacterSeries IDs
    new_series_ids = values.filter_map do |value|
      next if value.blank?

      record = if value.is_a?(Integer)
                 slug = LEGACY_SERIES_TO_SLUG[value]
                 slug ? CharacterSeries.find_by(slug: slug) : nil
               else
                 CharacterSeries.find_by(id: value) || CharacterSeries.find_by(slug: value)
               end

      record&.id
    end

    # Remove memberships not in the new list
    character_series_memberships.where.not(character_series_id: new_series_ids).destroy_all if persisted?

    # Add new memberships
    new_series_ids.each do |series_id|
      character_series_memberships.find_or_initialize_by(character_series_id: series_id)
    end
  end

  private

  # Decided at the save, not the commit: without_skill_build may only wrap the save.
  def capture_skill_build
    fingerprint = CharacterSkills::Build::Fingerprint
    @skill_build_pending = !self.class.skip_skill_build &&
                           (saved_changes.keys.intersect?(fingerprint::ATTRIBUTES) ||
                            saved_source_changes.intersect?(fingerprint::SOURCES))
  end

  def skill_inputs_changed?
    return false unless @skill_build_pending

    @skill_build_pending = false
    # Nothing to build from and nothing to report on: the job would be a no-op.
    source_sha256(:wiki_raw).present? || CharacterSkill.exists?(character_id: id)
  end

  def enqueue_skill_build
    CharacterSkills::BuildJob.perform_later(id)
  end

  def normalize_max_transcendence_stage
    self.max_transcendence_stage = 0 unless transcendence?
  end

  def validate_uncap_capabilities
    if transcendence? && max_transcendence_stage.to_i.zero?
      errors.add(:max_transcendence_stage, 'must be between 1 and 5 when transcendence is enabled')
    end

    errors.add(:transcendence, 'is not supported for special characters') if special? && transcendence?
    errors.add(:ulb, 'is only supported for special characters') if ulb? && !special?
    errors.add(:ulb, 'requires FLB') if ulb? && !flb?
  end

  def validate_series_values
    return if series.blank?

    invalid_values = series.reject { |s| GranblueEnums::CHARACTER_SERIES.value?(s) }
    return if invalid_values.empty?

    errors.add(:series, "contains invalid values: #{invalid_values.join(', ')}")
  end
end
