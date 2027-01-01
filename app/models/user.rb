# frozen_string_literal: true

class User < ApplicationRecord
  # Normalized before validation (so the uniqueness check compares like with like)
  # and in finders, so where(email:) and find_by(email:) match regardless of case.
  normalizes :email, with: ->(email) { email.strip.downcase }

  ##### ActiveRecord Associations
  has_many :parties, dependent: :destroy
  has_many :playlists, dependent: :destroy
  has_many :saved_sparks, dependent: :delete_all
  has_many :favorites, dependent: :destroy
  has_many :party_stickers, dependent: :destroy
  has_many :notifications, foreign_key: :recipient_id, inverse_of: :recipient, dependent: :delete_all
  has_many :collection_characters, dependent: :destroy
  has_many :collection_weapons, dependent: :destroy
  has_many :collection_summons, dependent: :destroy
  has_many :collection_job_accessories, dependent: :destroy
  has_many :collection_artifacts, dependent: :destroy
  has_many :collection_wonders, dependent: :delete_all
  has_many :support_summons, dependent: :destroy

  # Crew associations
  has_many :crew_memberships, dependent: :destroy
  # The scoped views below are rows of crew_memberships and crew_invitations,
  # whose dependent: :destroy already removes them; a second dependent here
  # would run the rows' own destroy callbacks twice.
  has_one :active_crew_membership, -> { where(retired: false) }, class_name: 'CrewMembership',
                                                                 inverse_of: :user, dependent: nil
  has_one :crew, through: :active_crew_membership
  has_many :crew_invitations, dependent: :destroy
  has_many :pending_crew_invitations, -> { where(status: :pending) }, class_name: 'CrewInvitation',
                                                                      inverse_of: :user, dependent: nil
  has_many :sent_crew_invitations, class_name: 'CrewInvitation', foreign_key: :invited_by_id, inverse_of: :invited_by,
                                   dependent: :nullify
  has_many :party_shares, foreign_key: :shared_by_id, inverse_of: :shared_by, dependent: :destroy
  has_many :user_edit_keys, dependent: :destroy
  has_many :user_identities, dependent: :destroy
  has_many :extension_auth_codes, dependent: :delete_all
  has_many :extension_versions, class_name: 'UserExtensionVersion', dependent: :delete_all, inverse_of: :user
  has_many :difficulty_drafts, dependent: :destroy

  # Records that belong to a crew, another user's party, or the audit trail
  # outlive the account; deleting it only removes the attribution.
  has_many :difficulty_change_logs, dependent: :nullify
  # Admin changes to this user's access, and the ones this user made as an admin
  has_many :access_changes, class_name: 'UserAccessChange', dependent: :nullify, inverse_of: :user
  has_many :made_access_changes, class_name: 'UserAccessChange', foreign_key: :actor_id, dependent: :nullify,
                                 inverse_of: :actor
  has_many :created_crew_rosters, class_name: 'CrewRoster', foreign_key: :created_by_id, inverse_of: :created_by,
                                  dependent: :nullify
  has_many :recorded_gw_scores, class_name: 'GwIndividualScore', foreign_key: :recorded_by_id, inverse_of: :recorded_by,
                                dependent: :nullify
  has_many :collection_source_parties, class_name: 'Party', foreign_key: :collection_source_user_id,
                                       inverse_of: :collection_source_user, dependent: :nullify
  # AccountDeletion::Purge releases claims first (and clears claim_confirmed),
  # so a destroy that finds one left over raises instead of hitting the FK.
  has_many :claimed_phantom_players, class_name: 'PhantomPlayer', foreign_key: :claimed_by_id,
                                     inverse_of: :claimed_by, dependent: :restrict_with_exception

  ##### ActiveRecord Validations
  USERNAME_FORMAT = /\A[a-zA-Z0-9_-]+\z/

  validates :username,
            presence: true,
            length: { minimum: 3, maximum: 26 },
            uniqueness: { case_sensitive: false }

  validates :username,
            format: { with: USERNAME_FORMAT, message: 'can only contain letters, numbers, underscores, and hyphens' },
            profanity: { languages: [:en], tier: :strict, reserved: true, message: 'is not available' },
            if: :should_validate_username_format?

  validates :display_name,
            length: { minimum: 3, maximum: 26 },
            profanity: { languages: %i[en ja], tier: :strict, message: 'contains inappropriate language' },
            allow_blank: true

  # Linked accounts on the profile. The lowest Granblue IDs have three digits.
  normalizes :youtube, with: ->(value) { YoutubeChannel.normalize(value) }
  normalizes :wiki_profile, with: ->(value) { WikiProfile.normalize(value) }

  validates :granblue_id,
            numericality: { only_integer: true, greater_than_or_equal_to: 100 },
            allow_nil: true

  validates :youtube,
            format: { with: YoutubeChannel::FORMAT, message: 'must be a channel handle or URL' },
            allow_nil: true

  validates :wiki_profile,
            format: { with: WikiProfile::FORMAT, message: 'must be a gbf.wiki username or user page URL' },
            allow_nil: true

  validates :description,
            length: { maximum: 140 },
            profanity: { languages: %i[en ja], tier: :strict, message: 'contains inappropriate language' },
            allow_blank: true

  validates :email,
            presence: true,
            uniqueness: true,
            email: true

  # Password validations. has_secure_password's own validations are off so that
  # accounts created with a login provider can exist without a password; these
  # replace them. A password signup is validated exactly as before, and a
  # password is validated whenever one is being set.
  validates :password,
            length: { minimum: 8 },
            presence: true,
            on: :create,
            unless: :provider_signup?

  validates :password,
            length: { minimum: 8 },
            on: :update,
            if: :password_digest_changed?

  validates :password,
            length: { minimum: 8 },
            on: :create,
            if: :provider_signup_with_password?

  validates :password_confirmation,
            presence: true,
            on: :create,
            unless: :provider_signup?

  validates :password_confirmation,
            presence: true,
            on: :update,
            if: :password_digest_changed?

  validates :password_confirmation,
            presence: true,
            on: :create,
            if: :provider_signup_with_password?

  validates :password, confirmation: true, allow_nil: true
  validate :password_digest_presence
  validate :password_within_bcrypt_limit

  # Avatars drawn for one person, keyed to their account id so a rename keeps
  # them. Only that account can pick one; the web app's picture list
  # (src/lib/utils/pictureData.ts) marks the same files with the same owner ids.
  EXCLUSIVE_PICTURES = {
    'custom_umikin' => '03e72999-a939-4b10-b23f-ee5b26ce4bc6', # umikin
    'custom_reverie' => 'f255037f-7483-4971-9274-89aea82a803e', # reverie
    'custom_jedmund' => '9c585fd6-ba4d-4983-afae-4f8d9190fc98' # jedmund
  }.freeze

  validate :picture_available_to_user, if: :will_save_change_to_picture?

  ##### ActiveModel Security
  has_secure_password validations: false

  RESET_TOKEN_EXPIRY = 1.hour
  RESET_TOKEN_COOLDOWN = 2.minutes
  VERIFICATION_TOKEN_EXPIRY = 24.hours
  VERIFICATION_TOKEN_COOLDOWN = 2.minutes
  DELETION_GRACE_PERIOD = 30.days

  ##### Enums
  # Enum for collection privacy levels (1-based to avoid JavaScript falsy 0 issues)
  enum :collection_privacy, {
    everyone: 1,
    crew_only: 2,
    private_collection: 3
  }, prefix: true

  ##### Callbacks
  before_validation :set_username_migrated, on: :create
  before_save :mark_username_migrated, if: :username_changed?

  ##### Instance Methods
  def display_name_or_username
    display_name.presence || username
  end

  def favorite_parties
    favorites.map(&:party)
  end

  def admin?
    role == 9
  end

  def editor?
    role.to_i >= 7
  end

  # Curators manage staff picks. Editors and admins are curators too.
  def curator?
    role.to_i >= 6
  end

  def password?
    password_digest.present?
  end

  # The user summary returned alongside OAuth tokens (POST /oauth/token and
  # social sign-in).
  def token_payload
    { id: id, username: username, role: role, deletion_scheduled_at: deletion_scheduled_at }
  end

  def deletion_scheduled?
    deletion_scheduled_at.present?
  end

  scope :due_for_deletion, -> { where(deletion_scheduled_at: ..Time.current) }

  # Usernames are unique case-insensitively, so lookups by name ignore case
  # too (/vazkii and /Vazkii are the same profile). Uses the lower(username)
  # index.
  scope :with_username, ->(name) { where('lower(username) = ?', name.to_s.downcase) }

  # Check if collection is viewable by another user
  def collection_viewable_by?(viewer)
    return true if self == viewer # Owners can always view their own collection

    case collection_privacy
    when 'everyone'
      true
    when 'crew_only'
      viewer.present? && in_same_crew_as?(viewer)
    else # 'private_collection', and anything unknown
      false
    end
  end

  # Check if support summons are viewable by another user.
  # Owners can always view their own; otherwise gated by a single public/private toggle.
  def support_summons_viewable_by?(viewer)
    return true if self == viewer

    support_summons_public
  end

  # Check if user is in same crew as another user
  def in_same_crew_as?(other_user)
    return false if other_user.blank?
    return false unless crew.present? && other_user.crew.present?

    crew.id == other_user.crew.id
  end

  # Get the user's crew role
  def crew_role
    active_crew_membership&.role
  end

  # Check if user is a crew officer (captain or vice captain)
  def crew_officer?
    crew_role.in?(%w[captain vice_captain])
  end

  # Check if user is a crew captain
  def crew_captain?
    crew_role == 'captain'
  end

  # Token and verification columns are written directly: a reset or a
  # verification mustn't fail on an unrelated validation (say, an old
  # username that predates the format rules).
  # rubocop:disable Rails/SkipsModelValidations
  def generate_reset_token!
    raw_token = SecureRandom.urlsafe_base64(32)
    update_columns(
      reset_password_token_digest: Digest::SHA256.hexdigest(raw_token),
      reset_password_sent_at: Time.current
    )
    raw_token
  end

  def reset_token_valid?(raw_token)
    return false if reset_password_token_digest.blank? || reset_password_sent_at.blank?
    return false if reset_password_sent_at < RESET_TOKEN_EXPIRY.ago

    ActiveSupport::SecurityUtils.secure_compare(Digest::SHA256.hexdigest(raw_token.to_s), reset_password_token_digest)
  end

  def clear_reset_token!
    update_columns(
      reset_password_token_digest: nil,
      reset_password_sent_at: nil
    )
  end

  def reset_token_cooldown?
    reset_password_sent_at.present? && reset_password_sent_at > RESET_TOKEN_COOLDOWN.ago
  end

  def generate_verification_token!
    raw_token = SecureRandom.urlsafe_base64(32)
    update_columns(
      email_verification_token_digest: Digest::SHA256.hexdigest(raw_token),
      email_verification_sent_at: Time.current
    )
    raw_token
  end

  def verification_token_valid?(raw_token)
    return false if email_verification_token_digest.blank? || email_verification_sent_at.blank?
    return false if email_verification_sent_at < VERIFICATION_TOKEN_EXPIRY.ago

    ActiveSupport::SecurityUtils.secure_compare(Digest::SHA256.hexdigest(raw_token.to_s), email_verification_token_digest)
  end

  def verify_email!
    update_columns(
      email_verified: true,
      email_verification_token_digest: nil,
      email_verification_sent_at: nil
    )
  end
  # rubocop:enable Rails/SkipsModelValidations

  def verification_token_cooldown?
    email_verification_sent_at.present? && email_verification_sent_at > VERIFICATION_TOKEN_COOLDOWN.ago
  end

  private

  # A new account created with a login provider: it has an identity to log in
  # with, so it doesn't need a password.
  def provider_signup?
    new_record? && user_identities.any?
  end

  def provider_signup_with_password?
    provider_signup? && password_digest.present?
  end

  # An exclusive avatar can only be set by the account it was drawn for.
  def picture_available_to_user
    owner_id = EXCLUSIVE_PICTURES[picture]
    return if owner_id.nil? || owner_id == id

    errors.add(:picture, 'is not available')
  end

  # Mirrors has_secure_password's presence check: a password signup needs a
  # password, and an account that has a password can't have it removed.
  def password_digest_presence
    return if password_digest.present?

    if new_record?
      errors.add(:password, :blank) unless provider_signup?
    elsif password_digest_was.present?
      errors.add(:password, :blank)
    end
  end

  def password_within_bcrypt_limit
    return if password.blank?
    return if password.bytesize <= ActiveModel::SecurePassword::MAX_PASSWORD_LENGTH_ALLOWED

    errors.add(:password, :password_too_long)
  end

  def should_validate_username_format?
    username_migrated? || username_changed?
  end

  def set_username_migrated
    self.username_migrated = true
  end

  def mark_username_migrated
    self.username_migrated = true
  end
end
