class CollectionCharacter < ApplicationRecord
  belongs_to :user
  belongs_to :character
  belongs_to :awakening, optional: true

  has_many :grid_characters, dependent: :nullify

  before_validation :clamp_transcendence_step
  before_save :add_default_awakening
  # prepend: the orphan callback must run before dependent: :nullify clears the
  # foreign key, or it finds no grid characters to mark.
  before_destroy :orphan_grid_items, prepend: true

  validates :character_id, uniqueness: { scope: :user_id,
                                         message: 'already exists in your collection' }
  validates :uncap_level, inclusion: { in: 0..6 }
  validates :transcendence_step, inclusion: { in: 0..5 }
  validates :awakening_level, inclusion: { in: 1..10 }

  validate :validate_rings
  validate :validate_awakening_compatibility
  validate :validate_awakening_level
  validate :validate_transcendence_requirements

  scope :by_element, ->(element) { joins(:character).where(characters: { element: element }) }
  scope :by_rarity, ->(rarity) { joins(:character).where(characters: { rarity: rarity }) }
  scope :by_race, lambda { |races|
    joins(:character).where('characters.race1 IN (?) OR characters.race2 IN (?)', races, races)
  }
  scope :by_proficiency, lambda { |proficiencies|
    joins(:character).where('characters.proficiency1 IN (?) OR characters.proficiency2 IN (?)', proficiencies, proficiencies)
  }
  scope :by_gender, ->(genders) { joins(:character).where(characters: { gender: genders }) }
  scope :by_series, lambda { |series_ids|
    joins(character: :character_series_records)
      .where(character_series: { id: series_ids })
      .distinct
  }
  scope :by_name, lambda { |query|
    joins(:character).where('characters.name_en ILIKE :q OR characters.name_jp ILIKE :q', q: "%#{sanitize_sql_like(query)}%")
  }
  # Matches any of the given ring states: "1"/"true" for ringed, "0"/"false" for not
  scope :by_perpetuity, lambda { |values|
    where(perpetuity: Array(values).map { |value| ActiveModel::Type::Boolean.new.cast(value) }.uniq)
  }
  scope :transcended, -> { where('transcendence_step > 0') }
  scope :with_awakening, -> { where.not(awakening_id: nil) }

  # Sorting scopes
  scope :sorted_by, lambda { |sort_key, locale = 'en'|
    name_col = locale == 'ja' ? 'characters.name_jp' : 'characters.name_en'
    case sort_key
    when 'name_asc'
      joins(:character).order(Arel.sql("#{name_col} ASC NULLS LAST"))
    when 'name_desc'
      joins(:character).order(Arel.sql("#{name_col} DESC NULLS LAST"))
    when 'element_asc'
      joins(:character).order('characters.element ASC')
    when 'element_desc'
      joins(:character).order('characters.element DESC')
    when 'proficiency_asc'
      joins(:character).order('characters.proficiency1 ASC')
    when 'proficiency_desc'
      joins(:character).order('characters.proficiency1 DESC')
    when 'release_date_desc'
      joins(:character).order(Arel.sql('characters.latest_date DESC NULLS LAST'))
    when 'release_date_asc'
      joins(:character).order(Arel.sql('characters.latest_date ASC NULLS LAST'))
    else
      order(created_at: :desc) # Default: newest first
    end
  }

  private

  def clamp_transcendence_step
    return if transcendence_step.nil? || transcendence_step.negative? || character.nil?

    self.transcendence_step = [transcendence_step, character.max_transcendence_stage].min
  end

  def validate_rings
    [ring1, ring2, ring3, ring4, earring].each_with_index do |ring, index|
      next unless ring['modifier'].present? || ring['strength'].present?

      errors.add(:base, "Ring #{index + 1} must have both modifier and strength") if ring['modifier'].blank? || ring['strength'].blank?
    end
  end

  def validate_awakening_compatibility
    return if awakening.blank?

    return if awakening.object_type == 'Character'

    errors.add(:awakening, 'must be a character awakening')
  end

  def validate_awakening_level
    return unless awakening_level.present? && awakening_level > 1 && awakening_id.blank?

    errors.add(:awakening_level, 'cannot be set without an awakening')
  end

  def validate_transcendence_requirements
    return unless transcendence_step.present? && transcendence_step.positive? && uncap_level < 5

    errors.add(:transcendence_step, "requires uncap level 5 (current: #{uncap_level})")
  end

  def add_default_awakening
    return unless awakening.nil?

    self.awakening = Awakening.where(slug: 'character-balanced').sole
  end

  # Marks party grid characters that used this collection character as orphaned, as the
  # other collection models do. Without this, deleting a character that's in a party
  # fails the grid_characters foreign key.
  def orphan_grid_items
    grid_characters.update_all(orphaned: true, collection_character_id: nil)
  end
end
