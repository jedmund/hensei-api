# This file is auto-generated from the current state of the database. Instead
# of editing this file, please use the migrations feature of Active Record to
# incrementally modify your database, and then regenerate this schema definition.
#
# This file is the source Rails uses to define your schema when running `bin/rails
# db:schema:load`. When creating a new database, `bin/rails db:schema:load` tends to
# be faster and is potentially less error prone than running all of your
# migrations from scratch. Old migrations may fail to apply correctly if those
# migrations use external dependencies or application code.
#
# It's strongly recommended that you check this file into your version control system.

ActiveRecord::Schema[8.1].define(version: 2027_01_01_000002) do
  # These are extensions that must be enabled in order to support this database
  enable_extension "btree_gin"
  enable_extension "pg_catalog.plpgsql"
  enable_extension "pg_stat_statements"
  enable_extension "pg_trgm"
  enable_extension "pgcrypto"

  create_table "app_updates", primary_key: "updated_at", id: :datetime, force: :cascade do |t|
    t.string "update_type", null: false
    t.string "version"
  end

  create_table "arcarum_blessing_levels", id: :uuid, default: -> { "gen_random_uuid()" }, force: :cascade do |t|
    t.uuid "arcarum_blessing_id", null: false
    t.integer "level", null: false
    t.text "description_en"
    t.text "description_jp"
    t.integer "cost", null: false
    t.integer "scintillas"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["arcarum_blessing_id", "level"], name: "index_arcarum_blessing_levels_on_arcarum_blessing_id_and_level", unique: true
    t.index ["arcarum_blessing_id"], name: "index_arcarum_blessing_levels_on_arcarum_blessing_id"
  end

  create_table "arcarum_blessings", id: :uuid, default: -> { "gen_random_uuid()" }, force: :cascade do |t|
    t.string "slug", null: false
    t.integer "arcana_number", null: false
    t.string "name_en"
    t.string "name_jp"
    t.boolean "released", default: false, null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["arcana_number"], name: "index_arcarum_blessings_on_arcana_number", unique: true
    t.index ["slug"], name: "index_arcarum_blessings_on_slug", unique: true
  end

  create_table "artifact_skills", id: :uuid, default: -> { "gen_random_uuid()" }, force: :cascade do |t|
    t.integer "skill_group", null: false
    t.integer "modifier", null: false
    t.string "name_en", null: false
    t.string "name_jp", null: false
    t.jsonb "base_values", default: [], null: false
    t.decimal "growth", precision: 15, scale: 2
    t.string "suffix_en", default: ""
    t.string "suffix_jp", default: ""
    t.string "polarity", default: "positive", null: false
    t.string "game_name_en"
    t.string "game_name_jp"
    t.integer "score_category"
    t.datetime "created_at", default: -> { "CURRENT_TIMESTAMP" }, null: false
    t.datetime "updated_at", default: -> { "CURRENT_TIMESTAMP" }, null: false
    t.index ["game_name_en"], name: "index_artifact_skills_on_game_name_en"
    t.index ["game_name_jp"], name: "index_artifact_skills_on_game_name_jp"
    t.index ["skill_group", "modifier"], name: "index_artifact_skills_on_skill_group_and_modifier", unique: true
    t.index ["skill_group"], name: "index_artifact_skills_on_skill_group"
  end

  create_table "artifacts", id: :uuid, default: -> { "gen_random_uuid()" }, force: :cascade do |t|
    t.string "granblue_id", null: false
    t.string "name_en", null: false
    t.string "name_jp"
    t.integer "proficiency"
    t.integer "rarity", default: 0, null: false
    t.date "release_date"
    t.datetime "created_at", default: -> { "CURRENT_TIMESTAMP" }, null: false
    t.datetime "updated_at", default: -> { "CURRENT_TIMESTAMP" }, null: false
    t.index ["granblue_id"], name: "index_artifacts_on_granblue_id", unique: true
    t.index ["proficiency"], name: "index_artifacts_on_proficiency"
    t.index ["rarity"], name: "index_artifacts_on_rarity"
  end

  create_table "awakenings", id: :uuid, default: -> { "gen_random_uuid()" }, force: :cascade do |t|
    t.string "name_en", null: false
    t.string "name_jp", null: false
    t.string "slug", null: false
    t.string "object_type", null: false
    t.integer "order", default: 0, null: false
    t.datetime "created_at", default: -> { "CURRENT_TIMESTAMP" }, null: false
    t.datetime "updated_at", default: -> { "CURRENT_TIMESTAMP" }, null: false
    t.index ["slug"], name: "index_awakenings_on_slug", unique: true
  end

  create_table "bullets", id: :uuid, default: -> { "gen_random_uuid()" }, force: :cascade do |t|
    t.string "granblue_id", null: false
    t.string "name_en", null: false
    t.string "name_jp"
    t.string "effect_en"
    t.string "effect_jp"
    t.string "slug", null: false
    t.integer "bullet_type", null: false
    t.integer "atk", default: 0, null: false
    t.boolean "hits_all", default: false, null: false
    t.integer "order", default: 0, null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.text "wiki_raw"
    t.index ["bullet_type"], name: "index_bullets_on_bullet_type"
    t.index ["granblue_id"], name: "index_bullets_on_granblue_id", unique: true
    t.index ["slug"], name: "index_bullets_on_slug", unique: true
  end

  create_table "character_series", id: :uuid, default: -> { "gen_random_uuid()" }, force: :cascade do |t|
    t.string "name_en", null: false
    t.string "name_jp", null: false
    t.string "slug", null: false
    t.integer "order", default: 0, null: false
    t.datetime "created_at", default: -> { "CURRENT_TIMESTAMP" }, null: false
    t.datetime "updated_at", default: -> { "CURRENT_TIMESTAMP" }, null: false
    t.index ["order"], name: "index_character_series_on_order"
    t.index ["slug"], name: "index_character_series_on_slug", unique: true
    t.index ["updated_at"], name: "index_character_series_on_updated_at"
  end

  create_table "character_series_memberships", id: :uuid, default: -> { "gen_random_uuid()" }, force: :cascade do |t|
    t.uuid "character_id", null: false
    t.uuid "character_series_id", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["character_id", "character_series_id"], name: "idx_char_series_membership_unique", unique: true
    t.index ["character_id"], name: "index_character_series_memberships_on_character_id"
    t.index ["character_series_id"], name: "index_character_series_memberships_on_character_series_id"
  end

  create_table "character_skill_version_links", id: :uuid, default: -> { "gen_random_uuid()" }, force: :cascade do |t|
    t.uuid "from_version_id", null: false
    t.uuid "to_version_id", null: false
    t.string "relation", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["from_version_id", "to_version_id", "relation"], name: "idx_character_skill_version_links_unique", unique: true
    t.index ["from_version_id"], name: "index_character_skill_version_links_on_from_version_id"
    t.index ["to_version_id"], name: "index_character_skill_version_links_on_to_version_id"
  end

  create_table "character_skill_versions", id: :uuid, default: -> { "gen_random_uuid()" }, force: :cascade do |t|
    t.uuid "character_skill_id", null: false
    t.string "name_en", null: false
    t.string "name_jp"
    t.text "description_en"
    t.text "description_jp"
    t.string "icon"
    t.string "type_color"
    t.integer "cooldown"
    t.integer "initial_cooldown"
    t.integer "duration_value"
    t.string "duration_unit"
    t.string "variant_role", null: false
    t.integer "ordinal", null: false
    t.integer "unlock_level"
    t.integer "enhance_levels", default: [], null: false, array: true
    t.integer "min_uncap"
    t.integer "transcendence_stage"
    t.string "trigger_type", default: "none", null: false
    t.string "trigger_value"
    t.boolean "cant_recast", default: false, null: false
    t.boolean "one_time_use", default: false, null: false
    t.boolean "auto_activate", default: false, null: false
    t.boolean "mimicable", default: false, null: false
    t.boolean "targets_all", default: false, null: false
    t.string "game_action_id"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.string "game_icon"
    t.jsonb "description_segments"
    t.index ["character_skill_id", "ordinal"], name: "idx_character_skill_versions_on_skill_and_ordinal"
    t.index ["character_skill_id"], name: "index_character_skill_versions_on_character_skill_id"
  end

  create_table "character_skills", id: :uuid, default: -> { "gen_random_uuid()" }, force: :cascade do |t|
    t.string "character_granblue_id", null: false
    t.string "kind", null: false
    t.integer "position", null: false
    t.string "game_action_id"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.uuid "character_id", null: false
    t.index ["character_granblue_id"], name: "index_character_skills_on_character_granblue_id"
    t.index ["character_id", "kind", "position"], name: "idx_character_skills_unique_slot", unique: true
  end

  create_table "characters", id: :uuid, default: -> { "gen_random_uuid()" }, force: :cascade do |t|
    t.string "name_en"
    t.string "name_jp"
    t.string "granblue_id"
    t.integer "rarity"
    t.integer "element"
    t.integer "proficiency1"
    t.integer "proficiency2"
    t.integer "gender"
    t.integer "race1"
    t.integer "race2"
    t.boolean "flb", default: false, null: false
    t.integer "min_hp"
    t.integer "max_hp"
    t.integer "max_hp_flb"
    t.integer "min_atk"
    t.integer "max_atk"
    t.integer "max_atk_flb"
    t.integer "base_da"
    t.integer "base_ta"
    t.float "ougi_ratio"
    t.float "ougi_ratio_flb"
    t.boolean "special", default: false, null: false
    t.boolean "transcendence", default: false, null: false
    t.integer "max_hp_transcendence"
    t.integer "max_atk_transcendence"
    t.integer "character_id", default: [], null: false, array: true
    t.string "wiki_en"
    t.date "release_date"
    t.date "flb_date"
    t.date "transcendence_date"
    t.string "wiki_ja", default: ""
    t.string "gamewith", default: ""
    t.string "kamigame", default: ""
    t.string "nicknames_en", default: [], null: false, array: true
    t.string "nicknames_jp", default: [], null: false, array: true
    t.integer "season"
    t.integer "series", default: [], null: false, array: true
    t.boolean "style_swap", default: false, null: false
    t.string "style_name_en"
    t.string "style_name_jp"
    t.boolean "gender_variants", default: false, null: false
    t.boolean "ulb", default: false, null: false
    t.integer "max_hp_ulb"
    t.integer "max_atk_ulb"
    t.date "ulb_date"
    t.integer "max_transcendence_stage", default: 0, null: false
    t.virtual "latest_date", type: :date, as: "GREATEST(release_date, flb_date, ulb_date, transcendence_date)", stored: true
    t.uuid "solomonis_zone_id"
    t.string "character_skill_build_fingerprint"
    t.datetime "created_at", default: -> { "CURRENT_TIMESTAMP" }, null: false
    t.datetime "updated_at", default: -> { "CURRENT_TIMESTAMP" }, null: false
    t.boolean "provisional", default: false, null: false
    t.index ["granblue_id", "style_swap"], name: "index_characters_on_granblue_id_and_style_swap", unique: true
    t.index ["latest_date", "id"], name: "index_characters_on_latest_date", order: { latest_date: :desc }
    t.index ["name_en"], name: "index_characters_on_name_en", opclass: :gin_trgm_ops, using: :gin
    t.index ["season"], name: "index_characters_on_season"
    t.index ["series"], name: "index_characters_on_series", using: :gin
    t.index ["solomonis_zone_id"], name: "index_characters_on_solomonis_zone_id"
    t.index ["updated_at"], name: "index_characters_on_updated_at"
  end

  create_table "charge_attacks", id: :uuid, default: -> { "gen_random_uuid()" }, force: :cascade do |t|
    t.string "owner_id", null: false
    t.string "owner_type", null: false
    t.uuid "skill_id", null: false
    t.integer "uncap_level"
    t.uuid "alt_skill_id"
    t.text "alt_condition"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["alt_skill_id"], name: "index_charge_attacks_on_alt_skill_id"
    t.index ["owner_type", "owner_id", "uncap_level"], name: "idx_on_owner_type_owner_id_uncap_level_b37b556440"
    t.index ["skill_id"], name: "index_charge_attacks_on_skill_id"
  end

  create_table "collection_artifacts", id: :uuid, default: -> { "gen_random_uuid()" }, force: :cascade do |t|
    t.uuid "user_id", null: false
    t.uuid "artifact_id", null: false
    t.integer "element", null: false
    t.integer "proficiency"
    t.integer "level", default: 1, null: false
    t.string "nickname"
    t.jsonb "skill1", default: {}, null: false
    t.jsonb "skill2", default: {}, null: false
    t.jsonb "skill3", default: {}, null: false
    t.jsonb "skill4", default: {}, null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.integer "reroll_slot"
    t.string "game_id"
    t.integer "attack_score"
    t.integer "defense_score"
    t.integer "special_score"
    t.integer "total_score"
    t.jsonb "raw_data"
    t.index ["artifact_id"], name: "index_collection_artifacts_on_artifact_id"
    t.index ["element"], name: "index_collection_artifacts_on_element"
    t.index ["user_id", "artifact_id"], name: "index_collection_artifacts_on_user_id_and_artifact_id"
    t.index ["user_id", "game_id"], name: "index_collection_artifacts_on_user_id_and_game_id", unique: true, where: "(game_id IS NOT NULL)"
    t.index ["user_id"], name: "index_collection_artifacts_on_user_id"
  end

  create_table "collection_characters", id: :uuid, default: -> { "gen_random_uuid()" }, force: :cascade do |t|
    t.uuid "user_id", null: false
    t.uuid "character_id", null: false
    t.integer "uncap_level", default: 0, null: false
    t.integer "transcendence_step", default: 0, null: false
    t.boolean "perpetuity", default: false, null: false
    t.uuid "awakening_id"
    t.integer "awakening_level", default: 1
    t.jsonb "ring1", default: {"modifier" => nil, "strength" => nil}, null: false
    t.jsonb "ring2", default: {"modifier" => nil, "strength" => nil}, null: false
    t.jsonb "ring3", default: {"modifier" => nil, "strength" => nil}, null: false
    t.jsonb "ring4", default: {"modifier" => nil, "strength" => nil}, null: false
    t.jsonb "earring", default: {"modifier" => nil, "strength" => nil}, null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["awakening_id"], name: "index_collection_characters_on_awakening_id"
    t.index ["character_id"], name: "index_collection_characters_on_character_id"
    t.index ["user_id", "character_id"], name: "index_collection_characters_on_user_id_and_character_id", unique: true
    t.index ["user_id"], name: "index_collection_characters_on_user_id"
  end

  create_table "collection_job_accessories", id: :uuid, default: -> { "gen_random_uuid()" }, force: :cascade do |t|
    t.uuid "user_id", null: false
    t.uuid "job_accessory_id", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["job_accessory_id"], name: "index_collection_job_accessories_on_job_accessory_id"
    t.index ["user_id", "job_accessory_id"], name: "idx_collection_job_acc_user_accessory", unique: true
    t.index ["user_id"], name: "index_collection_job_accessories_on_user_id"
  end

  create_table "collection_summons", id: :uuid, default: -> { "gen_random_uuid()" }, force: :cascade do |t|
    t.uuid "user_id", null: false
    t.uuid "summon_id", null: false
    t.integer "uncap_level", default: 0, null: false
    t.integer "transcendence_step", default: 0, null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.string "game_id"
    t.index ["summon_id"], name: "index_collection_summons_on_summon_id"
    t.index ["user_id", "game_id"], name: "index_collection_summons_on_user_id_and_game_id", unique: true, where: "(game_id IS NOT NULL)"
    t.index ["user_id", "summon_id"], name: "index_collection_summons_on_user_id_and_summon_id"
    t.index ["user_id"], name: "index_collection_summons_on_user_id"
  end

  create_table "collection_weapon_bullets", id: :uuid, default: -> { "gen_random_uuid()" }, force: :cascade do |t|
    t.uuid "collection_weapon_id", null: false
    t.uuid "bullet_id", null: false
    t.integer "position", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["bullet_id"], name: "index_collection_weapon_bullets_on_bullet_id"
    t.index ["collection_weapon_id", "position"], name: "idx_collection_weapon_bullets_unique", unique: true
    t.index ["collection_weapon_id"], name: "index_collection_weapon_bullets_on_collection_weapon_id"
  end

  create_table "collection_weapons", id: :uuid, default: -> { "gen_random_uuid()" }, force: :cascade do |t|
    t.uuid "user_id", null: false
    t.uuid "weapon_id", null: false
    t.integer "uncap_level", default: 0, null: false
    t.integer "transcendence_step", default: 0
    t.uuid "weapon_key1_id"
    t.uuid "weapon_key2_id"
    t.uuid "weapon_key3_id"
    t.uuid "weapon_key4_id"
    t.uuid "awakening_id"
    t.integer "awakening_level", default: 1, null: false
    t.float "ax_strength1"
    t.float "ax_strength2"
    t.integer "element"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.string "game_id"
    t.bigint "ax_modifier1_id"
    t.bigint "ax_modifier2_id"
    t.bigint "befoulment_modifier_id"
    t.float "befoulment_strength"
    t.integer "exorcism_level", default: 0
    t.integer "befoulment_permeation"
    t.integer "skill_level"
    t.index ["awakening_id"], name: "index_collection_weapons_on_awakening_id"
    t.index ["ax_modifier1_id"], name: "index_collection_weapons_on_ax_modifier1_id"
    t.index ["ax_modifier2_id"], name: "index_collection_weapons_on_ax_modifier2_id"
    t.index ["befoulment_modifier_id"], name: "index_collection_weapons_on_befoulment_modifier_id"
    t.index ["user_id", "game_id"], name: "index_collection_weapons_on_user_id_and_game_id", unique: true, where: "(game_id IS NOT NULL)"
    t.index ["user_id", "weapon_id"], name: "index_collection_weapons_on_user_id_and_weapon_id"
    t.index ["user_id"], name: "index_collection_weapons_on_user_id"
    t.index ["weapon_id"], name: "index_collection_weapons_on_weapon_id"
    t.index ["weapon_key1_id"], name: "index_collection_weapons_on_weapon_key1_id"
    t.index ["weapon_key2_id"], name: "index_collection_weapons_on_weapon_key2_id"
    t.index ["weapon_key3_id"], name: "index_collection_weapons_on_weapon_key3_id"
    t.index ["weapon_key4_id"], name: "index_collection_weapons_on_weapon_key4_id"
  end

  create_table "collection_wonders", id: :uuid, default: -> { "gen_random_uuid()" }, force: :cascade do |t|
    t.uuid "user_id", null: false
    t.uuid "wonder_id", null: false
    t.boolean "active", default: true, null: false
    t.integer "level"
    t.integer "evolution"
    t.integer "possession"
    t.string "image"
    t.jsonb "imported_bonuses"
    t.datetime "synced_at"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["user_id", "wonder_id"], name: "index_collection_wonders_on_user_id_and_wonder_id", unique: true
    t.index ["wonder_id"], name: "index_collection_wonders_on_wonder_id"
  end

  create_table "crew_gw_participations", id: :uuid, default: -> { "gen_random_uuid()" }, force: :cascade do |t|
    t.uuid "crew_id", null: false
    t.uuid "event_id", null: false
    t.bigint "preliminary_ranking"
    t.bigint "final_ranking"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["crew_id", "event_id"], name: "index_crew_gw_participations_on_crew_id_and_event_id", unique: true
    t.index ["crew_id"], name: "index_crew_gw_participations_on_crew_id"
    t.index ["event_id"], name: "index_crew_gw_participations_on_event_id"
  end

  create_table "crew_invitations", id: :uuid, default: -> { "gen_random_uuid()" }, force: :cascade do |t|
    t.uuid "crew_id", null: false
    t.uuid "user_id", null: false, comment: "Invitee"
    t.uuid "invited_by_id", null: false
    t.integer "status", default: 0, null: false
    t.datetime "expires_at"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.uuid "phantom_player_id"
    t.index ["crew_id", "user_id", "status"], name: "index_crew_invitations_on_crew_id_and_user_id_and_status"
    t.index ["crew_id"], name: "index_crew_invitations_on_crew_id"
    t.index ["invited_by_id"], name: "index_crew_invitations_on_invited_by_id"
    t.index ["phantom_player_id"], name: "index_crew_invitations_on_phantom_player_id"
    t.index ["user_id", "status"], name: "index_crew_invitations_on_user_id_and_status"
    t.index ["user_id"], name: "index_crew_invitations_on_user_id"
  end

  create_table "crew_memberships", id: :uuid, default: -> { "gen_random_uuid()" }, force: :cascade do |t|
    t.uuid "crew_id", null: false
    t.uuid "user_id", null: false
    t.integer "role", default: 0, null: false
    t.boolean "retired", default: false, null: false
    t.datetime "retired_at"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.datetime "joined_at"
    t.index ["crew_id", "role"], name: "index_crew_memberships_on_crew_id_and_role"
    t.index ["crew_id", "user_id"], name: "index_crew_memberships_on_crew_id_and_user_id", unique: true
    t.index ["crew_id"], name: "index_crew_memberships_on_crew_id"
    t.index ["user_id"], name: "index_crew_memberships_on_active_user", unique: true, where: "(retired = false)"
    t.index ["user_id"], name: "index_crew_memberships_on_user_id"
  end

  create_table "crew_rosters", id: :uuid, default: -> { "gen_random_uuid()" }, force: :cascade do |t|
    t.uuid "crew_id", null: false
    t.string "name", null: false
    t.integer "element", null: false
    t.jsonb "items", default: [], null: false
    t.uuid "created_by_id"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["created_by_id"], name: "index_crew_rosters_on_created_by_id"
    t.index ["crew_id", "element"], name: "index_crew_rosters_on_crew_id_and_element", unique: true
    t.index ["crew_id"], name: "index_crew_rosters_on_crew_id"
  end

  create_table "crews", id: :uuid, default: -> { "gen_random_uuid()" }, force: :cascade do |t|
    t.string "name", null: false
    t.string "gamertag"
    t.string "granblue_crew_id"
    t.text "description"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["gamertag"], name: "index_crews_on_gamertag", unique: true, where: "(gamertag IS NOT NULL)"
    t.index ["granblue_crew_id"], name: "index_crews_on_granblue_crew_id", unique: true, where: "(granblue_crew_id IS NOT NULL)"
    t.index ["name"], name: "index_crews_on_name"
  end

  create_table "data_migrations", primary_key: "version", id: :string, force: :cascade do |t|
  end

  create_table "data_versions", id: :uuid, default: -> { "gen_random_uuid()" }, force: :cascade do |t|
    t.string "filename", null: false
    t.datetime "imported_at", null: false
    t.index ["filename"], name: "index_data_versions_on_filename", unique: true
  end

  create_table "difficulties", id: :uuid, default: -> { "gen_random_uuid()" }, force: :cascade do |t|
    t.string "name", null: false
    t.string "slug", null: false
    t.text "description"
    t.decimal "min_score", precision: 5, scale: 2, default: "0.0", null: false
    t.decimal "max_score", precision: 5, scale: 2, default: "100.0", null: false
    t.integer "sort_order", default: 0, null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.string "image_key"
    t.index ["slug"], name: "index_difficulties_on_slug", unique: true
    t.index ["sort_order"], name: "index_difficulties_on_sort_order"
  end

  create_table "difficulty_change_logs", id: :uuid, default: -> { "gen_random_uuid()" }, force: :cascade do |t|
    t.uuid "user_id"
    t.text "note"
    t.jsonb "changes_payload", default: {}, null: false
    t.integer "ruleset_version_after"
    t.datetime "committed_at", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["committed_at"], name: "index_difficulty_change_logs_on_committed_at"
    t.index ["user_id"], name: "index_difficulty_change_logs_on_user_id"
  end

  create_table "difficulty_components", id: :uuid, default: -> { "gen_random_uuid()" }, force: :cascade do |t|
    t.string "name", null: false
    t.decimal "weight", precision: 6, scale: 2, default: "1.0", null: false
    t.boolean "enabled", default: true, null: false
    t.integer "min_count_to_score", default: 0, null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.decimal "target_max", precision: 8, scale: 2
    t.index ["name"], name: "index_difficulty_components_on_name", unique: true
  end

  create_table "difficulty_configs", id: :uuid, default: -> { "gen_random_uuid()" }, force: :cascade do |t|
    t.integer "ruleset_version", default: 1, null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index "(true)", name: "index_difficulty_configs_singleton", unique: true
  end

  create_table "difficulty_drafts", id: :uuid, default: -> { "gen_random_uuid()" }, force: :cascade do |t|
    t.uuid "user_id", null: false
    t.string "target_type", null: false
    t.uuid "target_id"
    t.string "operation", null: false
    t.jsonb "attributes_payload", default: {}, null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.datetime "target_updated_at"
    t.index ["user_id", "target_type", "target_id"], name: "index_difficulty_drafts_per_target", unique: true, where: "(target_id IS NOT NULL)"
    t.index ["user_id", "target_type"], name: "index_difficulty_drafts_on_user_id_and_target_type"
    t.index ["user_id"], name: "index_difficulty_drafts_on_user_id"
  end

  create_table "difficulty_rules", id: :uuid, default: -> { "gen_random_uuid()" }, force: :cascade do |t|
    t.string "component", null: false
    t.string "rule_type", null: false
    t.jsonb "params", default: {}, null: false
    t.decimal "weight", precision: 6, scale: 2, default: "1.0", null: false
    t.boolean "active", default: true, null: false
    t.string "name", null: false
    t.text "description"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["active"], name: "index_difficulty_rules_on_active"
    t.index ["component"], name: "index_difficulty_rules_on_component"
    t.index ["rule_type"], name: "index_difficulty_rules_on_rule_type"
  end

  create_table "effects", id: :uuid, default: -> { "gen_random_uuid()" }, force: :cascade do |t|
    t.string "name_en", null: false
    t.string "name_jp"
    t.text "description_en"
    t.text "description_jp"
    t.string "icon_path"
    t.integer "effect_type", null: false
    t.string "effect_class"
    t.uuid "effect_family_id"
    t.boolean "stackable", default: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["effect_class"], name: "index_effects_on_effect_class"
    t.index ["name_en"], name: "index_effects_on_name_en"
  end

  create_table "event_raids", id: :uuid, default: -> { "gen_random_uuid()" }, force: :cascade do |t|
    t.uuid "event_id", null: false
    t.uuid "raid_id", null: false
    t.integer "position", default: 0, null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.integer "unlock_day"
    t.index ["event_id", "raid_id"], name: "index_event_raids_on_event_id_and_raid_id", unique: true
    t.index ["raid_id"], name: "index_event_raids_on_raid_id"
  end

  create_table "events", id: :uuid, default: -> { "gen_random_uuid()" }, force: :cascade do |t|
    t.string "name_en", null: false
    t.string "name_jp"
    t.integer "kind", default: 0, null: false
    t.integer "element"
    t.integer "event_number"
    t.datetime "starts_at", null: false
    t.datetime "ends_at", null: false
    t.string "image_key"
    t.integer "status", default: 0, null: false
    t.jsonb "source_refs", default: {}, null: false
    t.jsonb "source_payload", default: {}, null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.string "series"
    t.string "wiki_en"
    t.string "gamewith"
    t.string "kamigame"
    t.string "image_key_jp"
    t.integer "second_element"
    t.integer "raid_unlock_hour"
    t.index ["ends_at"], name: "index_events_on_ends_at"
    t.index ["event_number"], name: "index_events_on_unite_and_fight_event_number", unique: true, where: "((kind = 3) AND (event_number IS NOT NULL))"
    t.index ["kind"], name: "index_events_on_kind"
    t.index ["series"], name: "index_events_on_series"
    t.index ["status", "starts_at"], name: "index_events_on_status_and_starts_at"
  end

  create_table "expedition_guide_effects", id: :uuid, default: -> { "gen_random_uuid()" }, force: :cascade do |t|
    t.uuid "party_id", null: false
    t.uuid "solomonis_guide_effect_id", null: false
    t.integer "count", default: 1, null: false
    t.string "display_value"
    t.integer "acquired_order"
    t.boolean "inherited", default: false, null: false
    t.string "note"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["party_id", "solomonis_guide_effect_id"], name: "index_expedition_guide_effects_on_party_and_effect", unique: true
    t.index ["party_id"], name: "index_expedition_guide_effects_one_inherited", unique: true, where: "inherited"
    t.index ["solomonis_guide_effect_id"], name: "index_expedition_guide_effects_on_solomonis_guide_effect_id"
    t.check_constraint "count >= 1", name: "expedition_guide_effects_count_positive"
  end

  create_table "extension_auth_codes", id: :uuid, default: -> { "gen_random_uuid()" }, force: :cascade do |t|
    t.uuid "user_id", null: false
    t.string "code_digest", null: false
    t.string "code_challenge", null: false
    t.datetime "expires_at", null: false
    t.datetime "used_at"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["code_digest"], name: "index_extension_auth_codes_on_code_digest", unique: true
    t.index ["expires_at"], name: "index_extension_auth_codes_on_expires_at"
    t.index ["user_id"], name: "index_extension_auth_codes_on_user_id"
  end

  create_table "favorites", id: :uuid, default: -> { "gen_random_uuid()" }, force: :cascade do |t|
    t.uuid "user_id"
    t.uuid "party_id"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["party_id"], name: "index_favorites_on_party_id"
    t.index ["user_id"], name: "index_favorites_on_user_id"
  end

  create_table "featured_parties", id: :uuid, default: -> { "gen_random_uuid()" }, force: :cascade do |t|
    t.uuid "event_id"
    t.uuid "party_id", null: false
    t.integer "position", default: 0, null: false
    t.string "note_en"
    t.string "note_jp"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["event_id", "party_id"], name: "index_featured_parties_on_event_id_and_party_id", unique: true
    t.index ["event_id"], name: "index_featured_parties_on_event_id"
    t.index ["party_id"], name: "index_featured_parties_on_party_id"
  end

  create_table "gacha_banner_rates", id: :uuid, default: -> { "gen_random_uuid()" }, force: :cascade do |t|
    t.uuid "gacha_banner_id", null: false
    t.integer "tab", null: false
    t.string "reward_id", null: false
    t.integer "rarity", null: false
    t.string "category", null: false
    t.decimal "percent", null: false
    t.boolean "rate_up", default: false, null: false
    t.string "name"
    t.string "character_name"
    t.string "season"
    t.index ["gacha_banner_id", "tab", "reward_id"], name: "index_gacha_banner_rates_on_banner_tab_reward", unique: true
    t.index ["gacha_banner_id"], name: "index_gacha_banner_rates_on_gacha_banner_id"
  end

  create_table "gacha_banners", id: :uuid, default: -> { "gen_random_uuid()" }, force: :cascade do |t|
    t.string "game_id", null: false
    t.string "name"
    t.datetime "starts_at", null: false
    t.datetime "ends_at", null: false
    t.jsonb "rarity_rates", default: {}, null: false
    t.datetime "fetched_at", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["game_id"], name: "index_gacha_banners_on_game_id", unique: true
    t.index ["starts_at"], name: "index_gacha_banners_on_starts_at"
  end

  create_table "gacha_rateups", id: :uuid, default: -> { "gen_random_uuid()" }, force: :cascade do |t|
    t.string "user_id"
    t.decimal "rate"
    t.datetime "created_at", default: -> { "CURRENT_TIMESTAMP" }, null: false
    t.string "drawable_type", null: false
    t.uuid "drawable_id", null: false
    t.index ["user_id", "drawable_type", "drawable_id"], name: "index_gacha_rateups_on_user_and_drawable"
    t.check_constraint "drawable_type IS NULL AND drawable_id IS NULL OR drawable_type IS NOT NULL AND drawable_id IS NOT NULL AND (drawable_type::text = ANY (ARRAY['Weapon'::character varying::text, 'Summon'::character varying::text]))", name: "gacha_rateups_drawable_pair"
  end

  create_table "grid_artifacts", id: :uuid, default: -> { "gen_random_uuid()" }, force: :cascade do |t|
    t.uuid "grid_character_id", null: false
    t.uuid "artifact_id", null: false
    t.integer "element", null: false
    t.integer "proficiency"
    t.integer "level", default: 1, null: false
    t.jsonb "skill1", default: {}, null: false
    t.jsonb "skill2", default: {}, null: false
    t.jsonb "skill3", default: {}, null: false
    t.jsonb "skill4", default: {}, null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.integer "reroll_slot"
    t.uuid "collection_artifact_id"
    t.boolean "orphaned", default: false, null: false
    t.index ["artifact_id"], name: "index_grid_artifacts_on_artifact_id"
    t.index ["collection_artifact_id"], name: "index_grid_artifacts_on_collection_artifact_id"
    t.index ["grid_character_id"], name: "index_grid_artifacts_on_grid_character_id", unique: true
    t.index ["orphaned"], name: "index_grid_artifacts_on_orphaned"
  end

  create_table "grid_character_role_assignments", id: :uuid, default: -> { "gen_random_uuid()" }, force: :cascade do |t|
    t.uuid "grid_character_id", null: false
    t.uuid "grid_character_role_id", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["grid_character_id", "grid_character_role_id"], name: "idx_gc_role_assignments_unique", unique: true
    t.index ["grid_character_id"], name: "index_grid_character_role_assignments_on_grid_character_id"
    t.index ["grid_character_role_id"], name: "idx_on_grid_character_role_id_36d875e35b"
  end

  create_table "grid_character_roles", id: :uuid, default: -> { "gen_random_uuid()" }, force: :cascade do |t|
    t.string "name_en", null: false
    t.string "name_jp"
    t.integer "sort_order"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.string "icon_key"
  end

  create_table "grid_characters", id: :uuid, default: -> { "gen_random_uuid()" }, force: :cascade do |t|
    t.uuid "party_id"
    t.uuid "character_id"
    t.integer "uncap_level"
    t.integer "position"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.boolean "perpetuity", default: false, null: false
    t.integer "transcendence_step", default: 0, null: false
    t.jsonb "ring1", default: {"modifier" => nil, "strength" => nil}, null: false
    t.jsonb "ring2", default: {"modifier" => nil, "strength" => nil}, null: false
    t.jsonb "ring3", default: {"modifier" => nil, "strength" => nil}, null: false
    t.jsonb "ring4", default: {"modifier" => nil, "strength" => nil}, null: false
    t.jsonb "earring", default: {"modifier" => nil, "strength" => nil}, null: false
    t.uuid "awakening_id"
    t.integer "awakening_level", default: 1
    t.uuid "collection_character_id"
    t.boolean "is_substitute", default: false, null: false
    t.jsonb "description"
    t.jsonb "full_auto_skills", default: {}, null: false
    t.boolean "orphaned", default: false, null: false
    t.boolean "brought_by_blessing", default: false, null: false
    t.index ["awakening_id"], name: "index_grid_characters_on_awakening_id"
    t.index ["character_id"], name: "index_grid_characters_on_character_id"
    t.index ["collection_character_id"], name: "index_grid_characters_on_collection_character_id"
    t.index ["orphaned"], name: "index_grid_characters_on_orphaned"
    t.index ["party_id", "position", "character_id"], name: "index_grid_characters_unique_substitute", unique: true, where: "is_substitute"
    t.index ["party_id", "position"], name: "index_grid_characters_on_party_id_and_position"
    t.index ["party_id"], name: "index_grid_characters_on_party_id"
  end

  create_table "grid_summons", id: :uuid, default: -> { "gen_random_uuid()" }, force: :cascade do |t|
    t.uuid "party_id"
    t.uuid "summon_id"
    t.integer "uncap_level"
    t.boolean "main"
    t.boolean "friend"
    t.integer "position"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.integer "transcendence_step", default: 0, null: false
    t.boolean "quick_summon", default: false
    t.uuid "collection_summon_id"
    t.boolean "orphaned", default: false, null: false
    t.boolean "is_substitute", default: false, null: false
    t.jsonb "description"
    t.boolean "notes_synced", default: false, null: false
    t.string "seal_state"
    t.integer "unseal_priority"
    t.index ["collection_summon_id"], name: "index_grid_summons_on_collection_summon_id"
    t.index ["orphaned"], name: "index_grid_summons_on_orphaned"
    t.index ["party_id", "position", "summon_id"], name: "index_grid_summons_unique_substitute", unique: true, where: "is_substitute"
    t.index ["party_id", "position"], name: "index_grid_summons_on_party_id_and_position"
    t.index ["party_id"], name: "index_grid_summons_on_party_id"
    t.index ["summon_id"], name: "index_grid_summons_on_summon_id"
  end

  create_table "grid_weapon_bullets", id: :uuid, default: -> { "gen_random_uuid()" }, force: :cascade do |t|
    t.uuid "grid_weapon_id", null: false
    t.uuid "bullet_id", null: false
    t.integer "position", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["bullet_id"], name: "index_grid_weapon_bullets_on_bullet_id"
    t.index ["grid_weapon_id", "position"], name: "index_grid_weapon_bullets_on_grid_weapon_id_and_position", unique: true
    t.index ["grid_weapon_id"], name: "index_grid_weapon_bullets_on_grid_weapon_id"
  end

  create_table "grid_weapons", id: :uuid, default: -> { "gen_random_uuid()" }, force: :cascade do |t|
    t.uuid "party_id"
    t.uuid "weapon_id"
    t.uuid "weapon_key1_id"
    t.uuid "weapon_key2_id"
    t.integer "uncap_level"
    t.boolean "mainhand"
    t.integer "position"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.uuid "weapon_key3_id"
    t.float "ax_strength1"
    t.float "ax_strength2"
    t.integer "element"
    t.integer "awakening_level", default: 1, null: false
    t.uuid "awakening_id"
    t.integer "transcendence_step", default: 0
    t.string "weapon_key4_id"
    t.uuid "collection_weapon_id"
    t.boolean "orphaned", default: false, null: false
    t.bigint "ax_modifier1_id"
    t.bigint "ax_modifier2_id"
    t.bigint "befoulment_modifier_id"
    t.float "befoulment_strength"
    t.integer "exorcism_level", default: 0
    t.boolean "is_substitute", default: false, null: false
    t.jsonb "description"
    t.boolean "notes_synced", default: false, null: false
    t.integer "befoulment_permeation"
    t.integer "skill_level"
    t.string "seal_state"
    t.integer "unseal_priority"
    t.index ["awakening_id"], name: "index_grid_weapons_on_awakening_id"
    t.index ["ax_modifier1_id"], name: "index_grid_weapons_on_ax_modifier1_id"
    t.index ["ax_modifier2_id"], name: "index_grid_weapons_on_ax_modifier2_id"
    t.index ["befoulment_modifier_id"], name: "index_grid_weapons_on_befoulment_modifier_id"
    t.index ["collection_weapon_id"], name: "index_grid_weapons_on_collection_weapon_id"
    t.index ["orphaned"], name: "index_grid_weapons_on_orphaned"
    t.index ["party_id", "position", "weapon_id"], name: "index_grid_weapons_unique_substitute", unique: true, where: "is_substitute"
    t.index ["party_id", "position"], name: "index_grid_weapons_on_party_id_and_position"
    t.index ["party_id"], name: "index_grid_weapons_on_party_id"
    t.index ["weapon_id"], name: "index_grid_weapons_on_weapon_id"
    t.index ["weapon_key1_id"], name: "index_grid_weapons_on_weapon_key1_id"
    t.index ["weapon_key2_id"], name: "index_grid_weapons_on_weapon_key2_id"
    t.index ["weapon_key3_id"], name: "index_grid_weapons_on_weapon_key3_id"
  end

  create_table "guidebooks", id: :uuid, default: -> { "gen_random_uuid()" }, force: :cascade do |t|
    t.string "granblue_id", null: false
    t.string "name_en", null: false
    t.string "name_jp", null: false
    t.string "description_en", null: false
    t.string "description_jp", null: false
    t.datetime "created_at", default: -> { "CURRENT_TIMESTAMP" }, null: false
    t.datetime "updated_at", default: -> { "CURRENT_TIMESTAMP" }, null: false
  end

  create_table "gw_crew_scores", id: :uuid, default: -> { "gen_random_uuid()" }, force: :cascade do |t|
    t.uuid "crew_gw_participation_id", null: false
    t.integer "round", null: false, comment: "0=prelims, 1=interlude, 2-5=finals day 1-4"
    t.bigint "crew_score", default: 0, null: false
    t.bigint "opponent_score"
    t.string "opponent_name"
    t.string "opponent_granblue_id"
    t.boolean "victory"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["crew_gw_participation_id", "round"], name: "index_gw_crew_scores_on_crew_gw_participation_id_and_round", unique: true
    t.index ["crew_gw_participation_id"], name: "index_gw_crew_scores_on_crew_gw_participation_id"
  end

  create_table "gw_individual_scores", id: :uuid, default: -> { "gen_random_uuid()" }, force: :cascade do |t|
    t.uuid "crew_gw_participation_id", null: false
    t.uuid "crew_membership_id"
    t.integer "round", null: false
    t.bigint "score", default: 0, null: false
    t.boolean "is_cumulative", default: false, null: false
    t.uuid "recorded_by_id"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.uuid "phantom_player_id"
    t.boolean "excused", default: false, null: false
    t.text "excuse_reason"
    t.index ["crew_gw_participation_id", "crew_membership_id", "round"], name: "idx_gw_individual_scores_unique", unique: true
    t.index ["crew_gw_participation_id"], name: "index_gw_individual_scores_on_crew_gw_participation_id"
    t.index ["crew_membership_id"], name: "index_gw_individual_scores_on_crew_membership_id"
    t.index ["phantom_player_id"], name: "index_gw_individual_scores_on_phantom_player_id"
    t.index ["recorded_by_id"], name: "index_gw_individual_scores_on_recorded_by_id"
  end

  create_table "historical_banner_items", id: :uuid, default: -> { "gen_random_uuid()" }, force: :cascade do |t|
    t.uuid "historical_banner_id", null: false
    t.string "granblue_id", null: false
    t.string "item_type", null: false
    t.string "role", null: false
    t.string "wiki_name", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["granblue_id"], name: "index_historical_banner_items_on_granblue_id"
    t.index ["historical_banner_id", "granblue_id", "role"], name: "index_historical_banner_items_unique", unique: true
    t.index ["historical_banner_id"], name: "index_historical_banner_items_on_historical_banner_id"
  end

  create_table "historical_banners", id: :uuid, default: -> { "gen_random_uuid()" }, force: :cascade do |t|
    t.string "key", null: false
    t.string "kind", null: false
    t.string "pool", null: false
    t.string "name"
    t.datetime "starts_at", null: false
    t.datetime "ends_at"
    t.decimal "ssr_rate"
    t.string "source_key", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["key"], name: "index_historical_banners_on_key", unique: true
    t.index ["pool", "starts_at"], name: "index_historical_banners_on_pool_and_starts_at"
  end

  create_table "job_accessories", id: :uuid, default: -> { "gen_random_uuid()" }, force: :cascade do |t|
    t.uuid "job_id"
    t.string "name_en", null: false
    t.string "name_jp", null: false
    t.string "granblue_id", null: false
    t.integer "rarity"
    t.date "release_date"
    t.integer "accessory_type"
    t.datetime "created_at", default: -> { "CURRENT_TIMESTAMP" }, null: false
    t.datetime "updated_at", default: -> { "CURRENT_TIMESTAMP" }, null: false
    t.index ["granblue_id"], name: "index_job_accessories_on_granblue_id", unique: true
    t.index ["job_id"], name: "index_job_accessories_on_job_id"
  end

  create_table "job_skills", id: :uuid, default: -> { "gen_random_uuid()" }, force: :cascade do |t|
    t.uuid "job_id"
    t.string "name_en", null: false
    t.string "name_jp", null: false
    t.string "slug", null: false
    t.integer "color", null: false
    t.boolean "main", default: false
    t.boolean "sub", default: false
    t.boolean "emp", default: false
    t.integer "order"
    t.boolean "base", default: false
    t.string "image_id"
    t.integer "action_id"
    t.datetime "created_at", default: -> { "CURRENT_TIMESTAMP" }, null: false
    t.datetime "updated_at", default: -> { "CURRENT_TIMESTAMP" }, null: false
    t.index ["action_id"], name: "index_job_skills_on_action_id"
    t.index ["image_id"], name: "index_job_skills_on_image_id"
    t.index ["job_id", "slug"], name: "index_job_skills_on_job_id_and_slug", unique: true
  end

  create_table "jobs", id: :uuid, default: -> { "gen_random_uuid()" }, force: :cascade do |t|
    t.string "name_en"
    t.string "name_jp"
    t.integer "proficiency1"
    t.integer "proficiency2"
    t.string "row"
    t.boolean "master_level", default: false, null: false
    t.integer "order"
    t.uuid "base_job_id"
    t.string "granblue_id"
    t.boolean "accessory", default: false
    t.integer "accessory_type", default: 0
    t.boolean "ultimate_mastery", default: false, null: false
    t.boolean "aux_weapon", default: false
    t.datetime "created_at", default: -> { "CURRENT_TIMESTAMP" }, null: false
    t.datetime "updated_at", default: -> { "CURRENT_TIMESTAMP" }, null: false
    t.index ["base_job_id"], name: "index_jobs_on_base_job_id"
    t.index ["granblue_id"], name: "index_jobs_on_granblue_id", unique: true
    t.index ["updated_at"], name: "index_jobs_on_updated_at"
  end

  create_table "notifications", id: :uuid, default: -> { "gen_random_uuid()" }, force: :cascade do |t|
    t.uuid "recipient_id", null: false
    t.uuid "actor_id"
    t.integer "kind", null: false
    t.string "subject_type", null: false
    t.uuid "subject_id", null: false
    t.string "group_key"
    t.integer "count", default: 1, null: false
    t.jsonb "payload", default: {}, null: false
    t.datetime "read_at"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["actor_id"], name: "index_notifications_on_actor_id"
    t.index ["recipient_id", "group_key"], name: "index_notifications_on_recipient_id_and_group_key", where: "(read_at IS NULL)"
    t.index ["recipient_id", "updated_at"], name: "index_notifications_on_recipient_id_and_updated_at"
    t.index ["recipient_id"], name: "index_notifications_on_recipient_id"
    t.index ["subject_type", "subject_id"], name: "index_notifications_on_subject_type_and_subject_id"
  end

  create_table "oauth_access_grants", id: :uuid, default: -> { "gen_random_uuid()" }, force: :cascade do |t|
    t.uuid "resource_owner_id", null: false
    t.uuid "application_id", null: false
    t.string "token", null: false
    t.integer "expires_in", null: false
    t.text "redirect_uri", null: false
    t.datetime "created_at", precision: nil, null: false
    t.datetime "revoked_at", precision: nil
    t.string "scopes"
    t.index ["token"], name: "index_oauth_access_grants_on_token", unique: true
  end

  create_table "oauth_access_tokens", id: :uuid, default: -> { "gen_random_uuid()" }, force: :cascade do |t|
    t.uuid "resource_owner_id"
    t.uuid "application_id"
    t.string "token", null: false
    t.string "refresh_token"
    t.integer "expires_in"
    t.datetime "revoked_at", precision: nil
    t.datetime "created_at", precision: nil, null: false
    t.string "scopes"
    t.string "previous_refresh_token", default: "", null: false
    t.index ["refresh_token"], name: "index_oauth_access_tokens_on_refresh_token", unique: true
    t.index ["resource_owner_id"], name: "index_oauth_access_tokens_on_resource_owner_id"
    t.index ["token"], name: "index_oauth_access_tokens_on_token", unique: true
  end

  create_table "oauth_applications", id: :uuid, default: -> { "gen_random_uuid()" }, force: :cascade do |t|
    t.string "name", null: false
    t.string "uid", null: false
    t.string "secret", null: false
    t.text "redirect_uri", null: false
    t.string "scopes", default: "", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["uid"], name: "index_oauth_applications_on_uid", unique: true
  end

  create_table "panel_lines", id: :uuid, default: -> { "gen_random_uuid()" }, force: :cascade do |t|
    t.string "boost_type", null: false
    t.string "series"
    t.string "label_en", null: false
    t.string "slug", null: false
    t.string "group_name", null: false
    t.integer "position", null: false
    t.datetime "manually_edited_at"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["boost_type", "series"], name: "index_panel_lines_on_boost_type_and_series", unique: true
    t.index ["position"], name: "index_panel_lines_on_position"
  end

  create_table "parties", id: :uuid, default: -> { "gen_random_uuid()" }, force: :cascade do |t|
    t.uuid "user_id"
    t.string "shortcode"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.boolean "extra", default: false, null: false
    t.string "name"
    t.text "description"
    t.uuid "raid_id"
    t.integer "element"
    t.integer "weapons_count", default: 0
    t.uuid "job_id"
    t.integer "master_level"
    t.uuid "skill1_id"
    t.uuid "skill2_id"
    t.uuid "skill3_id"
    t.uuid "skill0_id"
    t.boolean "full_auto", default: false, null: false
    t.boolean "auto_guard", default: false, null: false
    t.boolean "charge_attack", default: true, null: false
    t.integer "clear_time", default: 0, null: false
    t.integer "button_count"
    t.integer "chain_count"
    t.integer "turn_count"
    t.uuid "source_party_id"
    t.uuid "accessory_id"
    t.integer "characters_count", default: 0
    t.integer "summons_count", default: 0
    t.string "edit_key"
    t.uuid "local_id"
    t.integer "ultimate_mastery_level"
    t.uuid "guidebook3_id"
    t.uuid "guidebook1_id"
    t.uuid "guidebook2_id"
    t.boolean "auto_summon", default: false
    t.boolean "remix", default: false, null: false
    t.integer "visibility", default: 1, null: false
    t.string "video_url", limit: 2048
    t.integer "summon_count"
    t.uuid "collection_source_user_id"
    t.string "boost_mod"
    t.string "boost_side"
    t.boolean "solo", default: false, null: false
    t.datetime "last_updated"
    t.uuid "difficulty_id"
    t.decimal "difficulty_score", precision: 5, scale: 2
    t.jsonb "difficulty_breakdown"
    t.datetime "difficulty_computed_at"
    t.integer "difficulty_ruleset_version"
    t.jsonb "full_auto_skills", default: {}, null: false
    t.decimal "participation_score", precision: 12, scale: 4
    t.datetime "participation_computed_at"
    t.index ["accessory_id"], name: "index_parties_on_accessory_id"
    t.index ["boost_mod", "boost_side"], name: "index_parties_on_boost_mod_and_boost_side"
    t.index ["collection_source_user_id"], name: "index_parties_on_collection_source_user_id"
    t.index ["created_at"], name: "index_parties_on_created_at"
    t.index ["difficulty_computed_at"], name: "index_parties_on_difficulty_computed_at"
    t.index ["difficulty_id"], name: "index_parties_on_difficulty_id"
    t.index ["difficulty_score"], name: "index_parties_on_difficulty_score"
    t.index ["element"], name: "index_parties_on_element"
    t.index ["guidebook1_id"], name: "index_parties_on_guidebook1_id"
    t.index ["guidebook2_id"], name: "index_parties_on_guidebook2_id"
    t.index ["guidebook3_id"], name: "index_parties_on_guidebook3_id"
    t.index ["job_id"], name: "index_parties_on_job_id"
    t.index ["last_updated"], name: "index_parties_on_last_updated"
    t.index ["participation_computed_at"], name: "index_parties_on_participation_computed_at"
    t.index ["participation_score"], name: "index_parties_on_participation_score"
    t.index ["raid_id"], name: "index_parties_on_raid_id"
    t.index ["shortcode"], name: "index_parties_on_shortcode"
    t.index ["skill0_id"], name: "index_parties_on_skill0_id"
    t.index ["skill1_id"], name: "index_parties_on_skill1_id"
    t.index ["skill2_id"], name: "index_parties_on_skill2_id"
    t.index ["skill3_id"], name: "index_parties_on_skill3_id"
    t.index ["source_party_id"], name: "index_parties_on_source_party_id"
    t.index ["user_id"], name: "index_parties_on_user_id"
    t.index ["visibility", "created_at"], name: "index_parties_on_visibility_created_at"
    t.index ["weapons_count", "characters_count", "summons_count"], name: "index_parties_on_counters"
  end

  create_table "party_blessings", id: :uuid, default: -> { "gen_random_uuid()" }, force: :cascade do |t|
    t.uuid "party_id", null: false
    t.uuid "arcarum_blessing_id", null: false
    t.uuid "arcarum_blessing_level_id", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["arcarum_blessing_id"], name: "index_party_blessings_on_arcarum_blessing_id"
    t.index ["arcarum_blessing_level_id"], name: "index_party_blessings_on_arcarum_blessing_level_id"
    t.index ["party_id", "arcarum_blessing_id"], name: "index_party_blessings_on_party_id_and_arcarum_blessing_id", unique: true
  end

  create_table "party_shares", id: :uuid, default: -> { "gen_random_uuid()" }, force: :cascade do |t|
    t.uuid "party_id", null: false
    t.string "shareable_type", null: false
    t.uuid "shareable_id", null: false
    t.uuid "shared_by_id", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["party_id", "shareable_type", "shareable_id"], name: "index_party_shares_unique_per_shareable", unique: true
    t.index ["party_id"], name: "index_party_shares_on_party_id"
    t.index ["shareable_type", "shareable_id", "party_id"], name: "idx_party_shares_shareable_lookup"
    t.index ["shareable_type", "shareable_id"], name: "index_party_shares_on_shareable"
    t.index ["shareable_type", "shareable_id"], name: "index_party_shares_on_shareable_type_and_shareable_id"
    t.index ["shared_by_id"], name: "index_party_shares_on_shared_by_id"
  end

  create_table "party_stickers", id: :uuid, default: -> { "gen_random_uuid()" }, force: :cascade do |t|
    t.uuid "user_id", null: false
    t.uuid "party_id", null: false
    t.uuid "sticker_id", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.float "x"
    t.float "y"
    t.float "rotation"
    t.index ["created_at"], name: "index_party_stickers_on_created_at"
    t.index ["party_id", "sticker_id"], name: "index_party_stickers_on_party_id_and_sticker_id"
    t.index ["sticker_id"], name: "index_party_stickers_on_sticker_id"
    t.index ["user_id", "party_id"], name: "index_party_stickers_on_user_id_and_party_id", unique: true
  end

  create_table "party_view_days", id: :uuid, default: -> { "gen_random_uuid()" }, force: :cascade do |t|
    t.uuid "party_id", null: false
    t.date "date", null: false
    t.integer "views", default: 0, null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["date"], name: "index_party_view_days_on_date"
    t.index ["party_id", "date"], name: "index_party_view_days_on_party_id_and_date", unique: true
  end

  create_table "party_wonders", id: :uuid, default: -> { "gen_random_uuid()" }, force: :cascade do |t|
    t.uuid "party_id", null: false
    t.uuid "wonder_id", null: false
    t.integer "level"
    t.integer "evolution"
    t.integer "possession"
    t.string "image"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["party_id", "wonder_id"], name: "index_party_wonders_on_party_id_and_wonder_id", unique: true
    t.index ["wonder_id"], name: "index_party_wonders_on_wonder_id"
  end

  create_table "pg_search_documents", force: :cascade do |t|
    t.text "content"
    t.string "granblue_id"
    t.string "name_en"
    t.string "name_jp"
    t.integer "element"
    t.string "searchable_type"
    t.uuid "searchable_id"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["searchable_type", "searchable_id"], name: "index_pg_search_documents_on_searchable"
  end

  create_table "pghero_query_stats", force: :cascade do |t|
    t.text "database"
    t.text "user"
    t.text "query"
    t.bigint "query_hash"
    t.float "total_time"
    t.bigint "calls"
    t.datetime "captured_at", precision: nil
    t.index ["database", "captured_at"], name: "index_pghero_query_stats_on_database_and_captured_at"
  end

  create_table "phantom_players", id: :uuid, default: -> { "gen_random_uuid()" }, force: :cascade do |t|
    t.uuid "crew_id", null: false
    t.string "name", null: false
    t.string "granblue_id"
    t.text "notes"
    t.uuid "claimed_by_id"
    t.uuid "claimed_from_membership_id"
    t.boolean "claim_confirmed", default: false, null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.boolean "retired", default: false, null: false
    t.datetime "retired_at"
    t.datetime "joined_at"
    t.datetime "deleted_at"
    t.index ["claimed_by_id"], name: "index_phantom_players_on_claimed_by_id"
    t.index ["claimed_from_membership_id"], name: "index_phantom_players_on_claimed_from_membership_id"
    t.index ["crew_id", "granblue_id"], name: "index_phantom_players_on_crew_id_and_granblue_id", unique: true, where: "(granblue_id IS NOT NULL)"
    t.index ["crew_id"], name: "index_phantom_players_on_crew_id"
    t.index ["deleted_at"], name: "index_phantom_players_on_deleted_at"
  end

  create_table "playlist_parties", id: :uuid, default: -> { "gen_random_uuid()" }, force: :cascade do |t|
    t.uuid "playlist_id", null: false
    t.uuid "party_id", null: false
    t.integer "position"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["party_id"], name: "index_playlist_parties_on_party_id"
    t.index ["playlist_id", "party_id"], name: "index_playlist_parties_on_playlist_id_and_party_id", unique: true
    t.index ["playlist_id"], name: "index_playlist_parties_on_playlist_id"
  end

  create_table "playlists", id: :uuid, default: -> { "gen_random_uuid()" }, force: :cascade do |t|
    t.uuid "user_id", null: false
    t.string "title", null: false
    t.text "description"
    t.string "video_url"
    t.integer "visibility", default: 1, null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.string "slug", default: "", null: false
    t.index ["user_id", "slug"], name: "index_playlists_on_user_id_and_slug", unique: true
    t.index ["user_id", "title"], name: "index_playlists_on_user_id_and_title", unique: true
    t.index ["user_id"], name: "index_playlists_on_user_id"
  end

  create_table "raid_groups", id: :uuid, default: -> { "gen_random_uuid()" }, force: :cascade do |t|
    t.string "name_en", null: false
    t.string "name_jp", null: false
    t.integer "difficulty"
    t.integer "order", null: false
    t.integer "section", default: 1, null: false
    t.boolean "extra", default: false, null: false
    t.boolean "hl", default: true, null: false
    t.boolean "guidebooks", default: false, null: false
    t.boolean "unlimited", default: false, null: false
    t.string "content_mode"
    t.boolean "support_summon", default: true, null: false
    t.datetime "created_at", default: -> { "CURRENT_TIMESTAMP" }, null: false
    t.datetime "updated_at", default: -> { "CURRENT_TIMESTAMP" }, null: false
    t.index ["content_mode"], name: "index_raid_groups_on_content_mode"
  end

  create_table "raids", id: :uuid, default: -> { "gen_random_uuid()" }, force: :cascade do |t|
    t.string "name_en"
    t.string "name_jp"
    t.integer "level"
    t.integer "element"
    t.string "slug"
    t.uuid "group_id"
    t.integer "enemy_id"
    t.bigint "summon_id"
    t.bigint "quest_id"
    t.boolean "extra"
    t.integer "player_count", default: 18, null: false
    t.date "released_at"
    t.datetime "created_at", default: -> { "CURRENT_TIMESTAMP" }, null: false
    t.datetime "updated_at", default: -> { "CURRENT_TIMESTAMP" }, null: false
    t.string "short_name_en"
    t.string "short_name_jp"
    t.index ["released_at"], name: "index_raids_on_released_at"
    t.index ["slug"], name: "index_raids_on_slug", unique: true
    t.index ["updated_at"], name: "index_raids_on_updated_at"
  end

  create_table "saved_sparks", id: :uuid, default: -> { "gen_random_uuid()" }, force: :cascade do |t|
    t.uuid "user_id", null: false
    t.date "spark_date", null: false
    t.integer "draws", default: 300, null: false
    t.string "pool"
    t.string "season"
    t.string "characters", default: [], null: false, array: true
    t.string "moons", default: [], null: false, array: true
    t.string "summons", default: [], null: false, array: true
    t.string "sparked_column"
    t.integer "sparked_index"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.jsonb "sparked_marks", default: [], null: false
    t.uuid "collab_event_id"
    t.string "game_spark_key"
    t.datetime "game_spark_ends_at"
    t.integer "game_points"
    t.integer "recorded_draws", default: 0, null: false
    t.integer "lock_version", default: 0, null: false
    t.integer "exchanged_points", default: 0, null: false
    t.datetime "game_points_at"
    t.datetime "last_drawn_at"
    t.index ["collab_event_id"], name: "index_saved_sparks_on_collab_event_id"
    t.index ["user_id", "game_spark_key"], name: "index_saved_sparks_on_user_id_and_game_spark_key", unique: true, where: "(game_spark_key IS NOT NULL)"
    t.index ["user_id", "spark_date"], name: "index_saved_sparks_on_user_id_and_spark_date"
  end

  create_table "skill_effects", id: :uuid, default: -> { "gen_random_uuid()" }, force: :cascade do |t|
    t.uuid "character_skill_version_id", null: false
    t.uuid "status_id"
    t.integer "ordinal", null: false
    t.string "effect_type", null: false
    t.string "target"
    t.string "amount"
    t.string "amount_max"
    t.integer "duration_value"
    t.string "duration_unit"
    t.string "accuracy"
    t.string "stacking_frame"
    t.decimal "damage_pct", precision: 10, scale: 2
    t.integer "hit_count"
    t.integer "damage_cap"
    t.string "damage_element"
    t.decimal "heal_pct", precision: 10, scale: 2
    t.integer "heal_cap"
    t.text "raw"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.string "frame"
    t.string "element"
    t.integer "status_variant"
    t.string "status_variant_kind"
    t.string "game_status_id"
    t.string "category"
    t.string "label"
    t.index ["character_skill_version_id"], name: "index_skill_effects_on_character_skill_version_id"
    t.index ["effect_type"], name: "index_skill_effects_on_effect_type"
    t.index ["status_id"], name: "index_skill_effects_on_status_id"
  end

  create_table "skill_values", id: :uuid, default: -> { "gen_random_uuid()" }, force: :cascade do |t|
    t.uuid "skill_id", null: false
    t.integer "level", default: 1, null: false
    t.decimal "value"
    t.string "text_value"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["skill_id", "level"], name: "index_skill_values_on_skill_id_and_level", unique: true
    t.index ["skill_id"], name: "index_skill_values_on_skill_id"
  end

  create_table "skills", id: :uuid, default: -> { "gen_random_uuid()" }, force: :cascade do |t|
    t.string "name_en", null: false
    t.string "name_jp"
    t.text "description_en"
    t.text "description_jp"
    t.integer "skill_type"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["name_en"], name: "index_skills_on_name_en"
    t.index ["skill_type"], name: "index_skills_on_skill_type"
  end

  create_table "solomonis_expeditions", id: :uuid, default: -> { "gen_random_uuid()" }, force: :cascade do |t|
    t.uuid "party_id", null: false
    t.uuid "user_id"
    t.uuid "route_evoker_id", null: false
    t.integer "pledge_level", default: 0, null: false
    t.string "outcome"
    t.bigint "game_report_id"
    t.datetime "ended_at"
    t.jsonb "stats", default: {}, null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["party_id"], name: "index_solomonis_expeditions_on_party_id", unique: true
    t.index ["pledge_level"], name: "index_solomonis_expeditions_on_pledge_level"
    t.index ["route_evoker_id"], name: "index_solomonis_expeditions_on_route_evoker_id"
    t.index ["user_id", "game_report_id"], name: "index_solomonis_expeditions_on_user_and_game_report", unique: true, where: "((user_id IS NOT NULL) AND (game_report_id IS NOT NULL))"
    t.index ["user_id"], name: "index_solomonis_expeditions_on_user_id"
    t.check_constraint "outcome IS NULL OR (outcome::text = ANY (ARRAY['miasma_1'::character varying::text, 'miasma_2'::character varying::text, 'cleared'::character varying::text]))", name: "solomonis_expeditions_outcome_valid"
  end

  create_table "solomonis_guide_effects", id: :uuid, default: -> { "gen_random_uuid()" }, force: :cascade do |t|
    t.integer "granblue_id", null: false
    t.string "rarity", null: false
    t.boolean "stackable", default: false, null: false
    t.text "name_en"
    t.text "name_jp"
    t.integer "icon_category"
    t.integer "icon_type"
    t.string "target_type"
    t.integer "target_values", default: [], null: false, array: true
    t.uuid "character_id"
    t.string "availability"
    t.string "type_tags", array: true
    t.string "effect_tags", array: true
    t.boolean "needs_review", default: false, null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["character_id"], name: "index_solomonis_guide_effects_on_character_id"
    t.index ["granblue_id"], name: "index_solomonis_guide_effects_on_granblue_id", unique: true
    t.index ["rarity"], name: "index_solomonis_guide_effects_on_rarity"
    t.check_constraint "name_en IS NOT NULL OR name_jp IS NOT NULL", name: "solomonis_guide_effects_name_present"
  end

  create_table "sources", id: :uuid, default: -> { "gen_random_uuid()" }, force: :cascade do |t|
    t.string "kind", null: false
    t.string "key", default: "", null: false
    t.text "body", null: false
    t.string "sha256", limit: 64, null: false
    t.datetime "fetched_at"
    t.string "owner_type"
    t.uuid "owner_id"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.string "page_kind"
    t.index ["kind", "key", "fetched_at"], name: "index_sources_on_kind_key_fetched_at"
    t.index ["kind", "key"], name: "index_sources_on_shared_kind_key", unique: true, where: "(owner_id IS NULL)"
    t.index ["owner_type", "owner_id", "kind", "key"], name: "index_sources_on_owner_kind_key", unique: true, where: "(owner_id IS NOT NULL)"
    t.check_constraint "(owner_type IS NULL) = (owner_id IS NULL)", name: "sources_owner_pair"
    t.check_constraint "kind::text = ANY (ARRAY['wiki_raw'::character varying::text, 'wiki_raw_jp'::character varying::text, 'game_raw_en'::character varying::text, 'game_raw_jp'::character varying::text, 'wiki_status_list'::character varying::text, 'jp_skill_text'::character varying::text, 'expanded'::character varying::text, 'transclusion'::character varying::text, 'family_template'::character varying::text, 'icon_snapshot'::character varying::text, 'wiki_cargo'::character varying::text])", name: "sources_kind"
    t.check_constraint "page_kind IS NULL OR (page_kind::text = ANY (ARRAY['inline'::character varying::text, 'series_template'::character varying::text, 'key_determined'::character varying::text]))", name: "sources_page_kind"
  end

  create_table "spark_draws", id: :uuid, default: -> { "gen_random_uuid()" }, force: :cascade do |t|
    t.uuid "saved_spark_id", null: false
    t.integer "points_after", null: false
    t.string "digest", null: false
    t.integer "draw_count", null: false
    t.jsonb "items", default: [], null: false
    t.datetime "observed_at", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["saved_spark_id", "points_after", "digest"], name: "index_spark_draws_on_draw", unique: true
  end

  create_table "sparks", id: :uuid, default: -> { "gen_random_uuid()" }, force: :cascade do |t|
    t.string "user_id", null: false
    t.string "guild_ids", null: false, array: true
    t.integer "crystals", default: 0
    t.integer "tickets", default: 0
    t.integer "ten_tickets", default: 0
    t.string "target_type"
    t.bigint "target_id"
    t.datetime "updated_at", default: -> { "CURRENT_TIMESTAMP" }, null: false
    t.string "target_memo"
    t.index ["target_type", "target_id"], name: "index_sparks_on_target"
    t.index ["user_id"], name: "index_sparks_on_user_id", unique: true
  end

  create_table "statuses", id: :uuid, default: -> { "gen_random_uuid()" }, force: :cascade do |t|
    t.string "name_en", null: false
    t.string "name_jp"
    t.string "family"
    t.integer "level"
    t.string "category", null: false
    t.string "icon"
    t.string "wiki_slug"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.string "game_status_id"
    t.string "name_key", null: false
    t.string "variant_kind"
    t.text "description"
    t.boolean "mixed", default: false, null: false
    t.string "wiki_name", null: false
    t.string "qualifier"
    t.index ["family"], name: "index_statuses_on_family"
    t.index ["game_status_id"], name: "index_statuses_on_game_status_id"
    t.index ["name_en", "qualifier"], name: "index_statuses_on_name_en_and_qualifier", unique: true, nulls_not_distinct: true
    t.index ["name_en"], name: "index_statuses_on_name_en"
    t.index ["name_key"], name: "index_statuses_on_name_key", unique: true
  end

  create_table "stickers", id: :uuid, default: -> { "gen_random_uuid()" }, force: :cascade do |t|
    t.string "slug", null: false
    t.string "meaning_en", null: false
    t.string "meaning_jp"
    t.string "image_key"
    t.integer "position", default: 0, null: false
    t.boolean "active", default: true, null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.string "image_key_jp"
    t.index ["active", "position"], name: "index_stickers_on_active_and_position"
    t.index ["slug"], name: "index_stickers_on_slug", unique: true
  end

  create_table "substitutions", id: :uuid, default: -> { "gen_random_uuid()" }, force: :cascade do |t|
    t.string "grid_type", null: false
    t.uuid "grid_id", null: false
    t.string "substitute_grid_type", null: false
    t.uuid "substitute_grid_id", null: false
    t.integer "position", default: 0, null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["grid_type", "grid_id", "position"], name: "index_substitutions_on_slot_position", unique: true
    t.index ["grid_type", "grid_id"], name: "index_substitutions_on_grid"
    t.index ["substitute_grid_type", "substitute_grid_id"], name: "index_substitutions_on_substitute_grid"
  end

  create_table "summon_auras", id: :uuid, default: -> { "gen_random_uuid()" }, force: :cascade do |t|
    t.string "summon_granblue_id", null: false
    t.string "slot", default: "main", null: false
    t.string "target", null: false
    t.string "element"
    t.decimal "value"
    t.integer "uncap_level", default: 0, null: false
    t.integer "transcendence_stage", default: 0, null: false
    t.text "condition"
    t.text "description_en"
    t.text "description_jp"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.decimal "max_value"
    t.jsonb "scaling"
    t.index ["summon_granblue_id", "slot", "uncap_level", "transcendence_stage"], name: "index_summon_auras_on_summon_tier", unique: true
    t.index ["summon_granblue_id"], name: "index_summon_auras_on_summon_granblue_id"
  end

  create_table "summon_calls", id: :uuid, default: -> { "gen_random_uuid()" }, force: :cascade do |t|
    t.string "summon_granblue_id", null: false
    t.uuid "skill_id", null: false
    t.integer "cooldown"
    t.integer "uncap_level"
    t.uuid "alt_skill_id"
    t.text "alt_condition"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["alt_skill_id"], name: "index_summon_calls_on_alt_skill_id"
    t.index ["skill_id"], name: "index_summon_calls_on_skill_id"
    t.index ["summon_granblue_id", "uncap_level"], name: "index_summon_calls_on_summon_granblue_id_and_uncap_level"
    t.index ["summon_granblue_id"], name: "index_summon_calls_on_summon_granblue_id"
  end

  create_table "summon_series", id: :uuid, default: -> { "gen_random_uuid()" }, force: :cascade do |t|
    t.string "name_en", null: false
    t.string "name_jp", null: false
    t.string "slug", null: false
    t.integer "order", default: 0, null: false
    t.datetime "created_at", default: -> { "CURRENT_TIMESTAMP" }, null: false
    t.datetime "updated_at", default: -> { "CURRENT_TIMESTAMP" }, null: false
    t.index ["order"], name: "index_summon_series_on_order"
    t.index ["slug"], name: "index_summon_series_on_slug", unique: true
    t.index ["updated_at"], name: "index_summon_series_on_updated_at"
  end

  create_table "summons", id: :uuid, default: -> { "gen_random_uuid()" }, force: :cascade do |t|
    t.string "name_en"
    t.string "name_jp"
    t.string "granblue_id"
    t.integer "rarity"
    t.integer "element"
    t.string "series"
    t.boolean "flb", default: false, null: false
    t.boolean "ulb", default: false, null: false
    t.integer "max_level", default: 100, null: false
    t.integer "min_hp"
    t.integer "max_hp"
    t.integer "max_hp_flb"
    t.integer "max_hp_ulb"
    t.integer "min_atk"
    t.integer "max_atk"
    t.integer "max_atk_flb"
    t.integer "max_atk_ulb"
    t.boolean "subaura", default: false, null: false
    t.boolean "limit", default: false, null: false
    t.boolean "transcendence", default: false, null: false
    t.integer "max_atk_xlb"
    t.integer "max_hp_xlb"
    t.integer "summon_id"
    t.date "release_date"
    t.date "flb_date"
    t.date "ulb_date"
    t.string "wiki_en", default: ""
    t.string "wiki_ja", default: ""
    t.string "gamewith", default: ""
    t.string "kamigame", default: ""
    t.date "transcendence_date"
    t.string "nicknames_en", default: [], null: false, array: true
    t.string "nicknames_jp", default: [], null: false, array: true
    t.integer "promotions", default: [], null: false, array: true
    t.uuid "summon_series_id"
    t.virtual "latest_date", type: :date, as: "GREATEST(release_date, flb_date, ulb_date, transcendence_date)", stored: true
    t.boolean "support_eligible", default: true, null: false
    t.string "summon_aura_build_fingerprint"
    t.datetime "created_at", default: -> { "CURRENT_TIMESTAMP" }, null: false
    t.datetime "updated_at", default: -> { "CURRENT_TIMESTAMP" }, null: false
    t.string "aura_name_en"
    t.string "aura_name_jp"
    t.boolean "provisional", default: false, null: false
    t.index ["granblue_id"], name: "index_summons_on_granblue_id_unique", unique: true
    t.index ["latest_date", "id"], name: "index_summons_on_latest_date", order: { latest_date: :desc }
    t.index ["name_en"], name: "index_summons_on_name_en", opclass: :gin_trgm_ops, using: :gin
    t.index ["promotions"], name: "index_summons_on_promotions", using: :gin
    t.index ["summon_series_id"], name: "index_summons_on_summon_series_id"
    t.index ["updated_at"], name: "index_summons_on_updated_at"
  end

  create_table "support_summons", id: :uuid, default: -> { "gen_random_uuid()" }, force: :cascade do |t|
    t.uuid "user_id", null: false
    t.uuid "collection_summon_id", null: false
    t.integer "section", null: false
    t.integer "position", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.boolean "required", default: false, null: false
    t.index ["collection_summon_id"], name: "index_support_summons_on_collection_summon_id"
    t.index ["user_id", "section", "position"], name: "index_support_summons_on_user_id_and_section_and_position", unique: true
    t.index ["user_id"], name: "index_support_summons_on_user_id"
  end

  create_table "user_access_changes", id: :uuid, default: -> { "gen_random_uuid()" }, force: :cascade do |t|
    t.uuid "user_id"
    t.uuid "actor_id"
    t.string "kind", null: false
    t.integer "from_role"
    t.integer "to_role"
    t.datetime "created_at", null: false
    t.index ["actor_id"], name: "index_user_access_changes_on_actor_id"
    t.index ["user_id", "created_at"], name: "index_user_access_changes_on_user_id_and_created_at"
  end

  create_table "user_edit_keys", id: :uuid, default: -> { "gen_random_uuid()" }, force: :cascade do |t|
    t.uuid "user_id", null: false
    t.string "edit_key", null: false
    t.string "shortcode", null: false
    t.datetime "created_at", null: false
    t.index ["user_id", "edit_key"], name: "index_user_edit_keys_on_user_id_and_edit_key", unique: true
    t.index ["user_id"], name: "index_user_edit_keys_on_user_id"
  end

  create_table "user_extension_versions", id: :uuid, default: -> { "gen_random_uuid()" }, force: :cascade do |t|
    t.uuid "user_id", null: false
    t.string "version", null: false
    t.string "install_type", default: "unknown", null: false
    t.datetime "first_seen_at", null: false
    t.datetime "last_seen_at", null: false
    t.index ["last_seen_at"], name: "index_user_extension_versions_on_last_seen_at"
    t.index ["user_id", "version", "install_type"], name: "index_user_extension_versions_on_install", unique: true
  end

  create_table "user_identities", id: :uuid, default: -> { "gen_random_uuid()" }, force: :cascade do |t|
    t.uuid "user_id", null: false
    t.string "provider", null: false
    t.string "provider_uid", null: false
    t.string "email"
    t.boolean "email_verified", default: false, null: false
    t.boolean "is_private_email", default: false, null: false
    t.datetime "last_used_at"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["provider", "provider_uid"], name: "index_user_identities_on_provider_and_provider_uid", unique: true
    t.index ["user_id", "provider"], name: "index_user_identities_on_user_id_and_provider", unique: true
  end

  create_table "users", id: :uuid, default: -> { "gen_random_uuid()" }, force: :cascade do |t|
    t.string "email"
    t.string "password_digest"
    t.string "username"
    t.integer "granblue_id"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.string "picture", default: "gran"
    t.string "language", default: "en", null: false
    t.boolean "private", default: false, null: false
    t.string "element", default: "water", null: false
    t.integer "gender", default: 0, null: false
    t.string "theme", default: "system", null: false
    t.integer "role", default: 1, null: false
    t.integer "collection_privacy", default: 1, null: false
    t.boolean "show_gamertag", default: true, null: false
    t.string "reset_password_token_digest"
    t.datetime "reset_password_sent_at"
    t.boolean "email_verified", default: false, null: false
    t.string "email_verification_token_digest"
    t.datetime "email_verification_sent_at"
    t.string "wiki_profile"
    t.boolean "import_weapons", default: true, null: false
    t.integer "default_import_visibility", default: 1, null: false
    t.string "youtube"
    t.string "display_name"
    t.boolean "username_migrated", default: false, null: false
    t.boolean "simple_portraits", default: false, null: false
    t.string "default_rep_view", default: "weapons", null: false
    t.string "timezone"
    t.string "last_extension_version"
    t.datetime "last_extension_version_at"
    t.string "description", limit: 140
    t.boolean "support_summons_public", default: true, null: false
    t.datetime "password_prompt_dismissed_at"
    t.datetime "deletion_scheduled_at"
    t.datetime "wiki_export_guidelines_accepted_at"
    t.datetime "last_seen_at"
    t.datetime "notifications_seen_at"
    t.boolean "spark_capture", default: true, null: false
    t.index "lower((display_name)::text) text_pattern_ops", name: "index_users_on_lower_display_name"
    t.index "lower((username)::text) text_pattern_ops", name: "index_users_on_lower_username", unique: true
    t.index ["collection_privacy"], name: "index_users_on_collection_privacy"
    t.index ["deletion_scheduled_at"], name: "index_users_on_deletion_scheduled_at", where: "(deletion_scheduled_at IS NOT NULL)"
    t.index ["email"], name: "index_users_on_email", unique: true
    t.index ["last_seen_at"], name: "index_users_on_last_seen_at"
  end

  create_table "weapon_awakenings", id: :uuid, default: -> { "gen_random_uuid()" }, force: :cascade do |t|
    t.uuid "weapon_id", null: false
    t.uuid "awakening_id", null: false
    t.datetime "created_at", default: -> { "CURRENT_TIMESTAMP" }, null: false
    t.datetime "updated_at", default: -> { "CURRENT_TIMESTAMP" }, null: false
    t.index ["awakening_id"], name: "index_weapon_awakenings_on_awakening_id"
    t.index ["weapon_id"], name: "index_weapon_awakenings_on_weapon_id"
  end

  create_table "weapon_key_series", id: :uuid, default: -> { "gen_random_uuid()" }, force: :cascade do |t|
    t.uuid "weapon_key_id", null: false
    t.uuid "weapon_series_id", null: false
    t.datetime "created_at", default: -> { "CURRENT_TIMESTAMP" }, null: false
    t.datetime "updated_at", default: -> { "CURRENT_TIMESTAMP" }, null: false
    t.index ["updated_at"], name: "index_weapon_key_series_on_updated_at"
    t.index ["weapon_key_id", "weapon_series_id"], name: "index_weapon_key_series_on_weapon_key_id_and_weapon_series_id", unique: true
    t.index ["weapon_key_id"], name: "index_weapon_key_series_on_weapon_key_id"
    t.index ["weapon_series_id"], name: "index_weapon_key_series_on_weapon_series_id"
  end

  create_table "weapon_key_skills", id: :uuid, default: -> { "gen_random_uuid()" }, force: :cascade do |t|
    t.string "weapon_granblue_id", null: false
    t.uuid "weapon_key_id", null: false
    t.jsonb "versions", default: [], null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["weapon_granblue_id", "weapon_key_id"], name: "idx_on_weapon_granblue_id_weapon_key_id_6d03ca68a3", unique: true
    t.index ["weapon_key_id"], name: "index_weapon_key_skills_on_weapon_key_id"
  end

  create_table "weapon_keys", id: :uuid, default: -> { "gen_random_uuid()" }, force: :cascade do |t|
    t.string "name_en"
    t.string "name_jp"
    t.integer "slot"
    t.integer "group"
    t.integer "order"
    t.string "slug"
    t.integer "granblue_id"
    t.integer "series", default: [], null: false, array: true
    t.datetime "created_at", default: -> { "CURRENT_TIMESTAMP" }, null: false
    t.datetime "updated_at", default: -> { "CURRENT_TIMESTAMP" }, null: false
  end

  create_table "weapon_series", id: :uuid, default: -> { "gen_random_uuid()" }, force: :cascade do |t|
    t.string "name_en", null: false
    t.string "name_jp", null: false
    t.string "slug", null: false
    t.integer "order", default: 0, null: false
    t.boolean "extra", default: false, null: false
    t.boolean "element_changeable", default: false, null: false
    t.boolean "has_weapon_keys", default: false, null: false
    t.boolean "has_awakening", default: false, null: false
    t.integer "augment_type", default: 0, null: false
    t.integer "num_weapon_keys"
    t.boolean "summon_boosted"
    t.datetime "created_at", default: -> { "CURRENT_TIMESTAMP" }, null: false
    t.datetime "updated_at", default: -> { "CURRENT_TIMESTAMP" }, null: false
    t.integer "key_slot_min_uncaps", default: [], null: false, array: true
    t.index ["order"], name: "index_weapon_series_on_order"
    t.index ["slug"], name: "index_weapon_series_on_slug", unique: true
    t.index ["updated_at"], name: "index_weapon_series_on_updated_at"
  end

  create_table "weapon_series_variants", id: :uuid, default: -> { "gen_random_uuid()" }, force: :cascade do |t|
    t.uuid "weapon_series_id", null: false
    t.boolean "has_weapon_keys"
    t.boolean "has_awakening"
    t.integer "num_weapon_keys"
    t.integer "augment_type"
    t.boolean "element_changeable"
    t.boolean "extra"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.string "name", default: "", null: false
    t.index ["weapon_series_id"], name: "index_weapon_series_variants_on_weapon_series_id"
  end

  create_table "weapon_skill_boost_types", id: :uuid, default: -> { "gen_random_uuid()" }, force: :cascade do |t|
    t.string "key", null: false
    t.string "name_en", null: false
    t.string "name_jp"
    t.string "category", null: false
    t.decimal "grid_cap", precision: 12, scale: 2
    t.boolean "cap_is_flat", default: false, null: false
    t.string "stacking_rule", default: "additive", null: false
    t.text "notes"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.decimal "display_cap", precision: 12, scale: 2
    t.boolean "amplifiable"
    t.boolean "hidden", default: false, null: false
    t.index ["category"], name: "index_weapon_skill_boost_types_on_category"
    t.index ["key"], name: "index_weapon_skill_boost_types_on_key", unique: true
  end

  create_table "weapon_skill_data", id: :uuid, default: -> { "gen_random_uuid()" }, force: :cascade do |t|
    t.string "modifier", null: false
    t.string "boost_type", null: false
    t.string "series"
    t.string "size"
    t.string "formula_type", default: "flat", null: false
    t.decimal "sl1", precision: 10, scale: 4
    t.decimal "sl10", precision: 10, scale: 4
    t.decimal "sl15", precision: 10, scale: 4
    t.decimal "sl20", precision: 10, scale: 4
    t.decimal "sl25", precision: 10, scale: 4
    t.decimal "coefficient", precision: 10, scale: 4
    t.boolean "aura_boostable", default: false, null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.decimal "max_value", precision: 10, scale: 4
    t.uuid "weapon_skill_version_id"
    t.datetime "manually_edited_at"
    t.string "provenance"
    t.boolean "panel_hidden", default: false, null: false
    t.index ["modifier", "boost_type", "series", "size"], name: "index_wsd_canonical_uniqueness", unique: true, where: "(weapon_skill_version_id IS NULL)"
    t.index ["modifier"], name: "index_weapon_skill_data_on_modifier"
    t.index ["series"], name: "index_weapon_skill_data_on_series"
    t.index ["weapon_skill_version_id", "boost_type", "series", "size"], name: "index_wsd_versioned_uniqueness", unique: true, where: "(weapon_skill_version_id IS NOT NULL)"
    t.index ["weapon_skill_version_id"], name: "index_weapon_skill_data_on_weapon_skill_version_id"
  end

  create_table "weapon_skill_effects", id: :uuid, default: -> { "gen_random_uuid()" }, force: :cascade do |t|
    t.string "modifier", null: false
    t.string "boost_type", null: false
    t.string "series"
    t.string "scaling_kind", null: false
    t.decimal "value", precision: 12, scale: 4
    t.string "value_unit"
    t.decimal "per_copy_cap", precision: 14, scale: 4
    t.decimal "total_cap", precision: 14, scale: 4
    t.string "shared_cap_group"
    t.string "cap_formula"
    t.string "count_basis"
    t.integer "count_cap"
    t.jsonb "condition", default: {}, null: false
    t.string "target_instance"
    t.string "depends_on", default: [], null: false, array: true
    t.boolean "aura_boostable", default: false, null: false
    t.boolean "seraphic_affected", default: false, null: false
    t.string "stacking", default: "additive", null: false
    t.string "applies_to", default: "element_allies", null: false
    t.boolean "battle_interaction", default: false, null: false
    t.text "notes"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.string "key_slug"
    t.string "frame_rule"
    t.uuid "weapon_skill_version_id"
    t.datetime "manually_edited_at"
    t.string "provenance"
    t.index ["key_slug"], name: "index_weapon_skill_effects_on_key_slug"
    t.index ["modifier", "boost_type", "scaling_kind", "key_slug", "condition"], name: "index_wse_canonical_uniqueness", unique: true, where: "(weapon_skill_version_id IS NULL)"
    t.index ["modifier"], name: "index_weapon_skill_effects_on_modifier"
    t.index ["weapon_skill_version_id", "boost_type", "scaling_kind", "condition"], name: "index_wse_versioned_uniqueness", unique: true, where: "(weapon_skill_version_id IS NOT NULL)"
    t.index ["weapon_skill_version_id"], name: "index_weapon_skill_effects_on_weapon_skill_version_id"
  end

  create_table "weapon_skill_families", id: :uuid, default: -> { "gen_random_uuid()" }, force: :cascade do |t|
    t.string "name", null: false
    t.boolean "aura_boostable"
    t.jsonb "boosts", default: [], null: false
    t.jsonb "icon_stems", default: {}, null: false
    t.string "color"
    t.datetime "imported_at"
    t.datetime "manually_edited_at"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["name"], name: "index_weapon_skill_families_on_name", unique: true
  end

  create_table "weapon_skill_versions", id: :uuid, default: -> { "gen_random_uuid()" }, force: :cascade do |t|
    t.uuid "weapon_skill_id", null: false
    t.uuid "skill_id", null: false
    t.integer "ordinal", null: false
    t.integer "unlock_level"
    t.integer "min_uncap"
    t.integer "transcendence_stage", default: 0, null: false
    t.string "icon"
    t.string "skill_modifier"
    t.string "skill_series"
    t.string "skill_size"
    t.boolean "main_hand_only", default: false, null: false
    t.boolean "mc_only", default: false, null: false
    t.boolean "scales_with_skill_level", default: true, null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.string "multiplier_frame"
    t.string "modifier_override"
    t.string "series_override"
    t.string "size_override"
    t.jsonb "suppressed_boosts", default: [], null: false
    t.datetime "overrides_edited_at"
    t.text "description_en"
    t.text "description_jp"
    t.index ["skill_id"], name: "index_weapon_skill_versions_on_skill_id"
    t.index ["skill_series"], name: "index_weapon_skill_versions_on_skill_series"
    t.index ["weapon_skill_id", "ordinal"], name: "idx_weapon_skill_versions_on_skill_and_ordinal", unique: true
    t.index ["weapon_skill_id"], name: "index_weapon_skill_versions_on_weapon_skill_id"
  end

  create_table "weapon_skills", id: :uuid, default: -> { "gen_random_uuid()" }, force: :cascade do |t|
    t.string "weapon_granblue_id", null: false
    t.integer "position", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["weapon_granblue_id", "position"], name: "index_weapon_skills_on_weapon_position", unique: true
    t.index ["weapon_granblue_id"], name: "index_weapon_skills_on_weapon_granblue_id"
  end

  create_table "weapon_stat_modifiers", force: :cascade do |t|
    t.string "slug", null: false
    t.string "name_en", null: false
    t.string "name_jp"
    t.string "category", null: false
    t.string "stat"
    t.integer "polarity", default: 1, null: false
    t.string "suffix"
    t.float "base_min"
    t.float "base_max"
    t.integer "game_skill_id"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.float "reduction_step"
    t.string "ax_group"
    t.decimal "secondary_min", precision: 8, scale: 2
    t.decimal "secondary_max", precision: 8, scale: 2
    t.jsonb "ax_secondaries", default: {}, null: false
    t.index ["category"], name: "index_weapon_stat_modifiers_on_category"
    t.index ["game_skill_id"], name: "index_weapon_stat_modifiers_on_game_skill_id", unique: true
    t.index ["slug"], name: "index_weapon_stat_modifiers_on_slug", unique: true
  end

  create_table "weapons", id: :uuid, default: -> { "gen_random_uuid()" }, force: :cascade do |t|
    t.string "name_en"
    t.string "name_jp"
    t.string "granblue_id"
    t.integer "rarity"
    t.integer "element"
    t.integer "proficiency"
    t.boolean "flb", default: false, null: false
    t.boolean "ulb", default: false, null: false
    t.integer "max_level", default: 100, null: false
    t.integer "max_skill_level", default: 10, null: false
    t.integer "min_hp"
    t.integer "max_hp"
    t.integer "max_hp_flb"
    t.integer "max_hp_ulb"
    t.integer "min_atk"
    t.integer "max_atk"
    t.integer "max_atk_flb"
    t.integer "max_atk_ulb"
    t.boolean "extra", default: false, null: false
    t.boolean "limit", default: false, null: false
    t.integer "max_awakening_level"
    t.date "release_date"
    t.date "flb_date"
    t.date "ulb_date"
    t.string "wiki_en"
    t.string "wiki_ja"
    t.string "gamewith"
    t.string "kamigame"
    t.string "nicknames_en", default: [], null: false, array: true
    t.string "nicknames_jp", default: [], null: false, array: true
    t.boolean "transcendence", default: false
    t.date "transcendence_date"
    t.string "recruits"
    t.integer "new_series"
    t.integer "promotions", default: [], null: false, array: true
    t.uuid "weapon_series_id"
    t.integer "extra_prerequisite"
    t.string "forged_from"
    t.uuid "forge_chain_id"
    t.integer "forge_order"
    t.integer "max_exorcism_level"
    t.uuid "weapon_series_variant_id"
    t.jsonb "element_variant_ids"
    t.integer "bullet_slots", default: [], null: false, array: true
    t.virtual "latest_date", type: :date, as: "GREATEST(release_date, flb_date, ulb_date, transcendence_date)", stored: true
    t.string "weapon_skill_build_fingerprint"
    t.datetime "weapon_skill_built_at"
    t.datetime "created_at", default: -> { "CURRENT_TIMESTAMP" }, null: false
    t.datetime "updated_at", default: -> { "CURRENT_TIMESTAMP" }, null: false
    t.uuid "collab_event_id"
    t.boolean "provisional", default: false, null: false
    t.index ["collab_event_id"], name: "index_weapons_on_collab_event_id"
    t.index ["forge_chain_id"], name: "index_weapons_on_forge_chain_id"
    t.index ["forged_from"], name: "index_weapons_on_forged_from"
    t.index ["granblue_id"], name: "index_weapons_on_granblue_id_unique", unique: true
    t.index ["latest_date", "id"], name: "index_weapons_on_latest_date", order: { latest_date: :desc }
    t.index ["name_en"], name: "index_weapons_on_name_en", opclass: :gin_trgm_ops, using: :gin
    t.index ["promotions"], name: "index_weapons_on_promotions", using: :gin
    t.index ["recruits"], name: "index_weapons_on_recruits"
    t.index ["updated_at"], name: "index_weapons_on_updated_at"
    t.index ["weapon_series_id"], name: "index_weapons_on_weapon_series_id"
    t.index ["weapon_series_variant_id"], name: "index_weapons_on_weapon_series_variant_id"
  end

  create_table "wonder_categories", id: :uuid, default: -> { "gen_random_uuid()" }, force: :cascade do |t|
    t.string "granblue_id", null: false
    t.string "name_en", null: false
    t.string "name_jp"
    t.integer "category_type", null: false
    t.integer "sort_order", default: 0, null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["granblue_id"], name: "index_wonder_categories_on_granblue_id", unique: true
  end

  create_table "wonder_effect_links", id: :uuid, default: -> { "gen_random_uuid()" }, force: :cascade do |t|
    t.uuid "wonder_id", null: false
    t.uuid "wonder_effect_id", null: false
    t.integer "position", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["wonder_effect_id"], name: "index_wonder_effect_links_on_wonder_effect_id"
    t.index ["wonder_id", "position"], name: "index_wonder_effect_links_on_wonder_id_and_position", unique: true
  end

  create_table "wonder_effects", id: :uuid, default: -> { "gen_random_uuid()" }, force: :cascade do |t|
    t.integer "action_id"
    t.text "text_en"
    t.text "text_jp"
    t.jsonb "details", default: {}, null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["action_id"], name: "index_wonder_effects_on_action_id", unique: true, where: "(action_id IS NOT NULL)"
  end

  create_table "wonder_evolution_caps", id: :uuid, default: -> { "gen_random_uuid()" }, force: :cascade do |t|
    t.uuid "wonder_id", null: false
    t.integer "evolution", null: false
    t.integer "max_level", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["wonder_id", "evolution"], name: "index_wonder_evolution_caps_on_wonder_id_and_evolution", unique: true
  end

  create_table "wonder_level_bonuses", id: :uuid, default: -> { "gen_random_uuid()" }, force: :cascade do |t|
    t.uuid "wonder_id", null: false
    t.integer "level", null: false
    t.string "stat", null: false
    t.integer "value", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["wonder_id", "level"], name: "index_wonder_level_bonuses_on_wonder_id_and_level", unique: true
  end

  create_table "wonders", id: :uuid, default: -> { "gen_random_uuid()" }, force: :cascade do |t|
    t.string "granblue_id", null: false
    t.uuid "wonder_category_id", null: false
    t.string "name_en", null: false
    t.string "name_jp"
    t.text "description_en"
    t.text "description_jp"
    t.string "kind", default: "fixed", null: false
    t.integer "max_level"
    t.integer "max_evolution", default: 0, null: false
    t.integer "element"
    t.boolean "battle_relevant", default: false, null: false
    t.boolean "hidden_in_unite_and_fight", default: false, null: false
    t.integer "sort_order", default: 0, null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.string "required_character_series"
    t.integer "required_character_game_ids", default: [], null: false, array: true
    t.index ["granblue_id"], name: "index_wonders_on_granblue_id", unique: true
    t.index ["wonder_category_id"], name: "index_wonders_on_wonder_category_id"
  end

  add_foreign_key "arcarum_blessing_levels", "arcarum_blessings", on_delete: :cascade
  add_foreign_key "character_series_memberships", "character_series"
  add_foreign_key "character_series_memberships", "characters"
  add_foreign_key "character_skill_version_links", "character_skill_versions", column: "from_version_id"
  add_foreign_key "character_skill_version_links", "character_skill_versions", column: "to_version_id"
  add_foreign_key "character_skill_versions", "character_skills"
  add_foreign_key "character_skills", "characters"
  add_foreign_key "characters", "raids", column: "solomonis_zone_id"
  add_foreign_key "charge_attacks", "skills"
  add_foreign_key "charge_attacks", "skills", column: "alt_skill_id"
  add_foreign_key "collection_artifacts", "artifacts"
  add_foreign_key "collection_artifacts", "users"
  add_foreign_key "collection_characters", "awakenings"
  add_foreign_key "collection_characters", "characters"
  add_foreign_key "collection_characters", "users"
  add_foreign_key "collection_job_accessories", "job_accessories"
  add_foreign_key "collection_job_accessories", "users"
  add_foreign_key "collection_summons", "summons"
  add_foreign_key "collection_summons", "users"
  add_foreign_key "collection_weapon_bullets", "bullets"
  add_foreign_key "collection_weapon_bullets", "collection_weapons"
  add_foreign_key "collection_weapons", "awakenings"
  add_foreign_key "collection_weapons", "users"
  add_foreign_key "collection_weapons", "weapon_keys", column: "weapon_key1_id"
  add_foreign_key "collection_weapons", "weapon_keys", column: "weapon_key2_id"
  add_foreign_key "collection_weapons", "weapon_keys", column: "weapon_key3_id"
  add_foreign_key "collection_weapons", "weapon_keys", column: "weapon_key4_id"
  add_foreign_key "collection_weapons", "weapon_stat_modifiers", column: "ax_modifier1_id"
  add_foreign_key "collection_weapons", "weapon_stat_modifiers", column: "ax_modifier2_id"
  add_foreign_key "collection_weapons", "weapon_stat_modifiers", column: "befoulment_modifier_id"
  add_foreign_key "collection_weapons", "weapons"
  add_foreign_key "collection_wonders", "users", on_delete: :cascade
  add_foreign_key "collection_wonders", "wonders"
  add_foreign_key "crew_gw_participations", "crews"
  add_foreign_key "crew_gw_participations", "events"
  add_foreign_key "crew_invitations", "crews"
  add_foreign_key "crew_invitations", "phantom_players"
  add_foreign_key "crew_invitations", "users"
  add_foreign_key "crew_invitations", "users", column: "invited_by_id"
  add_foreign_key "crew_memberships", "crews"
  add_foreign_key "crew_memberships", "users"
  add_foreign_key "crew_rosters", "crews"
  add_foreign_key "crew_rosters", "users", column: "created_by_id"
  add_foreign_key "difficulty_change_logs", "users"
  add_foreign_key "difficulty_drafts", "users"
  add_foreign_key "effects", "effects", column: "effect_family_id"
  add_foreign_key "event_raids", "events"
  add_foreign_key "event_raids", "raids"
  add_foreign_key "expedition_guide_effects", "parties", on_delete: :cascade
  add_foreign_key "expedition_guide_effects", "solomonis_guide_effects"
  add_foreign_key "extension_auth_codes", "users"
  add_foreign_key "favorites", "parties"
  add_foreign_key "favorites", "users"
  add_foreign_key "featured_parties", "events"
  add_foreign_key "featured_parties", "parties"
  add_foreign_key "gacha_banner_rates", "gacha_banners", on_delete: :cascade
  add_foreign_key "grid_artifacts", "artifacts"
  add_foreign_key "grid_artifacts", "collection_artifacts"
  add_foreign_key "grid_artifacts", "grid_characters"
  add_foreign_key "grid_character_role_assignments", "grid_character_roles"
  add_foreign_key "grid_character_role_assignments", "grid_characters"
  add_foreign_key "grid_characters", "awakenings"
  add_foreign_key "grid_characters", "characters"
  add_foreign_key "grid_characters", "collection_characters"
  add_foreign_key "grid_characters", "parties"
  add_foreign_key "grid_summons", "collection_summons"
  add_foreign_key "grid_summons", "parties"
  add_foreign_key "grid_summons", "summons"
  add_foreign_key "grid_weapon_bullets", "bullets"
  add_foreign_key "grid_weapon_bullets", "grid_weapons"
  add_foreign_key "grid_weapons", "awakenings"
  add_foreign_key "grid_weapons", "collection_weapons"
  add_foreign_key "grid_weapons", "parties"
  add_foreign_key "grid_weapons", "weapon_keys", column: "weapon_key3_id"
  add_foreign_key "grid_weapons", "weapon_stat_modifiers", column: "ax_modifier1_id"
  add_foreign_key "grid_weapons", "weapon_stat_modifiers", column: "ax_modifier2_id"
  add_foreign_key "grid_weapons", "weapon_stat_modifiers", column: "befoulment_modifier_id"
  add_foreign_key "grid_weapons", "weapons"
  add_foreign_key "gw_crew_scores", "crew_gw_participations"
  add_foreign_key "gw_individual_scores", "crew_gw_participations"
  add_foreign_key "gw_individual_scores", "crew_memberships"
  add_foreign_key "gw_individual_scores", "phantom_players"
  add_foreign_key "gw_individual_scores", "users", column: "recorded_by_id"
  add_foreign_key "historical_banner_items", "historical_banners", on_delete: :cascade
  add_foreign_key "notifications", "users", column: "actor_id", on_delete: :nullify
  add_foreign_key "notifications", "users", column: "recipient_id", on_delete: :cascade
  add_foreign_key "oauth_access_grants", "oauth_applications", column: "application_id"
  add_foreign_key "oauth_access_tokens", "oauth_applications", column: "application_id"
  add_foreign_key "parties", "difficulties"
  add_foreign_key "parties", "guidebooks", column: "guidebook1_id"
  add_foreign_key "parties", "guidebooks", column: "guidebook2_id"
  add_foreign_key "parties", "guidebooks", column: "guidebook3_id"
  add_foreign_key "parties", "job_accessories", column: "accessory_id"
  add_foreign_key "parties", "job_skills", column: "skill0_id"
  add_foreign_key "parties", "job_skills", column: "skill1_id"
  add_foreign_key "parties", "job_skills", column: "skill2_id"
  add_foreign_key "parties", "job_skills", column: "skill3_id"
  add_foreign_key "parties", "jobs"
  add_foreign_key "parties", "parties", column: "source_party_id"
  add_foreign_key "parties", "raids"
  add_foreign_key "parties", "users"
  add_foreign_key "parties", "users", column: "collection_source_user_id"
  add_foreign_key "party_blessings", "arcarum_blessing_levels"
  add_foreign_key "party_blessings", "arcarum_blessings"
  add_foreign_key "party_blessings", "parties", on_delete: :cascade
  add_foreign_key "party_shares", "parties"
  add_foreign_key "party_shares", "users", column: "shared_by_id"
  add_foreign_key "party_stickers", "parties"
  add_foreign_key "party_stickers", "stickers"
  add_foreign_key "party_stickers", "users"
  add_foreign_key "party_view_days", "parties", on_delete: :cascade
  add_foreign_key "party_wonders", "parties", on_delete: :cascade
  add_foreign_key "party_wonders", "wonders"
  add_foreign_key "phantom_players", "crew_memberships", column: "claimed_from_membership_id"
  add_foreign_key "phantom_players", "crews"
  add_foreign_key "phantom_players", "users", column: "claimed_by_id"
  add_foreign_key "playlist_parties", "parties"
  add_foreign_key "playlist_parties", "playlists"
  add_foreign_key "playlists", "users"
  add_foreign_key "raids", "raid_groups", column: "group_id", name: "raids_group_id_fkey"
  add_foreign_key "saved_sparks", "events", column: "collab_event_id", on_delete: :nullify
  add_foreign_key "saved_sparks", "users", on_delete: :cascade
  add_foreign_key "skill_effects", "character_skill_versions"
  add_foreign_key "skill_effects", "statuses"
  add_foreign_key "skill_values", "skills"
  add_foreign_key "solomonis_expeditions", "characters", column: "route_evoker_id"
  add_foreign_key "solomonis_expeditions", "parties", on_delete: :cascade
  add_foreign_key "solomonis_expeditions", "users", on_delete: :nullify
  add_foreign_key "solomonis_guide_effects", "characters", on_delete: :nullify
  add_foreign_key "spark_draws", "saved_sparks", on_delete: :cascade
  add_foreign_key "summon_calls", "skills"
  add_foreign_key "summon_calls", "skills", column: "alt_skill_id"
  add_foreign_key "summons", "summon_series"
  add_foreign_key "support_summons", "collection_summons"
  add_foreign_key "support_summons", "users"
  add_foreign_key "user_access_changes", "users", column: "actor_id", on_delete: :nullify
  add_foreign_key "user_access_changes", "users", on_delete: :nullify
  add_foreign_key "user_edit_keys", "users"
  add_foreign_key "user_extension_versions", "users"
  add_foreign_key "user_identities", "users"
  add_foreign_key "weapon_awakenings", "awakenings"
  add_foreign_key "weapon_awakenings", "weapons"
  add_foreign_key "weapon_key_series", "weapon_keys"
  add_foreign_key "weapon_key_series", "weapon_series"
  add_foreign_key "weapon_key_skills", "weapon_keys"
  add_foreign_key "weapon_series_variants", "weapon_series"
  add_foreign_key "weapon_skill_data", "weapon_skill_versions", on_delete: :cascade
  add_foreign_key "weapon_skill_effects", "weapon_skill_versions", on_delete: :cascade
  add_foreign_key "weapon_skill_versions", "skills"
  add_foreign_key "weapon_skill_versions", "weapon_skills"
  add_foreign_key "weapons", "events", column: "collab_event_id", on_delete: :nullify
  add_foreign_key "weapons", "weapon_series"
  add_foreign_key "weapons", "weapon_series_variants"
  add_foreign_key "wonder_effect_links", "wonder_effects"
  add_foreign_key "wonder_effect_links", "wonders", on_delete: :cascade
  add_foreign_key "wonder_evolution_caps", "wonders", on_delete: :cascade
  add_foreign_key "wonder_level_bonuses", "wonders", on_delete: :cascade
  add_foreign_key "wonders", "wonder_categories"
end
