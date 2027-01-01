# frozen_string_literal: true

module Api
  module V1
    class WeaponBlueprint < ApiBlueprint
      field :name do |w|
        {
          en: w.name_en,
          ja: w.name_jp
        }
      end

      # Primary information
      fields :granblue_id, :element, :proficiency,
             :max_level, :max_skill_level, :max_awakening_level, :max_exorcism_level,
             :limit, :rarity, :promotions, :forge_order, :extra,
             :element_variant_ids

      field :bullet_slots, if: ->(_field_name, w, _options) { w.bullet_slots.present? }

      # Series - returns full object with flags resolved through variant overrides
      field :series do |w|
        next nil if w.weapon_series.blank?

        {
          id: w.weapon_series_id,
          slug: w.weapon_series.slug,
          name: {
            en: w.weapon_series.name_en,
            ja: w.weapon_series.name_jp
          },
          has_weapon_keys: w.effective_has_weapon_keys,
          has_awakening: w.effective_has_awakening,
          augment_type: w.effective_augment_type,
          ax_type: w.effective_ax_type,
          num_weapon_keys: w.effective_num_weapon_keys,
          key_slot_min_uncaps: w.weapon_series.key_slot_min_uncaps,
          extra: w.effective_extra,
          element_changeable: w.effective_element_changeable,
          weapon_series_variant_id: w.weapon_series_variant_id,
          weapon_series_variant_name: w.weapon_series_variant&.name
        }
      end

      field :promotion_names do |w|
        w.promotion_names
      end

      # Uncap information
      field :uncap do |w|
        {
          flb: w.flb,
          ulb: w.ulb,
          transcendence: w.transcendence,
          extra_prerequisite: w.extra_prerequisite
        }
      end

      view :preview do
        excludes :name, :proficiency, :max_level, :max_skill_level, :max_awakening_level,
                 :max_exorcism_level, :limit, :rarity, :promotions,
                 :forge_order, :extra, :series, :promotion_names
      end

      # Minimal view for party list cards — just enough for image rendering.
      # Series is trimmed to id/slug so reps can pick transcendence-stage art.
      view :list do
        excludes :name, :proficiency, :max_level, :max_skill_level, :max_awakening_level,
                 :max_exorcism_level, :limit, :rarity, :promotions,
                 :forge_order, :extra, :promotion_names

        field :series do |w|
          next nil if w.weapon_series.blank?

          { id: w.weapon_series_id, slug: w.weapon_series.slug }
        end
      end

      # Minimal view for the element-variant lookup endpoint.
      # Retains only granblue_id and element_variant_ids — consumed by the
      # extension to map variant game-ids back to base granblue_ids.
      view :variants do
        excludes :name, :element, :proficiency, :max_level, :max_skill_level,
                 :max_awakening_level, :max_exorcism_level, :limit, :rarity,
                 :promotions, :forge_order, :extra, :series,
                 :promotion_names, :uncap, :bullet_slots
      end

      view :stats do
        field :hp do |w|
          {
            min_hp: w.min_hp,
            max_hp: w.max_hp,
            max_hp_flb: w.max_hp_flb,
            max_hp_ulb: w.max_hp_ulb
          }
        end

        field :atk do |w|
          {
            min_atk: w.min_atk,
            max_atk: w.max_atk,
            max_atk_flb: w.max_atk_flb,
            max_atk_ulb: w.max_atk_ulb
          }
        end
      end

      view :dates do
        field :release_date
        field :flb_date
        field :ulb_date
        field :transcendence_date
      end

      view :grid do
        include_view :dates

        field :forged_from do |w|
          next nil if w.forged_from.blank?

          parent = w.base_weapon
          next nil unless parent

          {
            id: parent.id,
            granblue_id: parent.granblue_id,
            name: {
              en: parent.name_en,
              ja: parent.name_jp
            }
          }
        end

        field :recruits do |w|
          next nil if w.recruits.blank?

          character = w.recruited_character
          next nil unless character

          series_records = character.ordered_series_records
          series = if series_records.any?
                     series_records.map do |record|
                       {
                         id: record.id,
                         slug: record.slug,
                         name: {
                           en: record.name_en,
                           ja: record.name_jp
                         }
                       }
                     end
                   else
                     character.series
                   end

          {
            id: character.id,
            granblue_id: character.granblue_id,
            name: {
              en: character.name_en,
              ja: character.name_jp
            },
            element: character.element,
            season: character.season,
            series: series,
            style_swap: character.style_swap
          }
        end
      end

      SOURCE_DATES = ->(_field, _weapon, options) { options[:source_dates] }

      view :full do
        include_view :stats
        include_view :grid
        # Added from the game when a banner started, and not checked by an editor yet
        field :provisional
        # When the stored wikitext was fetched (EN gbf.wiki / JP gbf-wiki.com). Read from
        # `sources` (a query per weapon), so only when the weapon itself is rendered
        # (source_dates: true), not for each weapon nested in a party or collection.
        field :wiki_raw_fetched_at, if: SOURCE_DATES
        field :wiki_raw_jp_fetched_at, if: SOURCE_DATES
        field :awakenings do |weapon|
          AwakeningBlueprint.render_as_hash(weapon.awakenings)
        end

        field :weapon_skills do |weapon|
          WeaponSkillBlueprint.render_as_hash(weapon.weapon_skills)
        end

        # When the skill build last ran for this weapon (nil: never), so the editor can
        # tell "not built yet" from "built, and has no skills"
        field :skills_built_at do |weapon|
          weapon.weapon_skill_built_at
        end

        field :nicknames do |w|
          {
            en: w.nicknames_en,
            ja: w.nicknames_jp
          }
        end

        field :wiki do |w|
          {
            en: w.wiki_en,
            ja: w.wiki_ja
          }
        end

        fields :gamewith, :kamigame

        # The collab a Collab-only weapon belongs to
        field :collab_event do |w|
          next nil if w.collab_event.blank?

          {
            id: w.collab_event.id,
            name: { en: w.collab_event.name_en, ja: w.collab_event.name_jp },
            starts_at: w.collab_event.starts_at
          }
        end

        field :forge_chain do |w|
          next nil if w.forge_chain_id.blank?

          w.forge_chain_weapons.select { |fw| fw.element == w.element }.sort_by(&:forge_order).map do |weapon|
            {
              id: weapon.id,
              granblue_id: weapon.granblue_id,
              name: {
                en: weapon.name_en,
                ja: weapon.name_jp
              },
              forge_order: weapon.forge_order
            }
          end
        end
      end

      # Separate view for raw data - only used by dedicated endpoint
      view :raw do
        excludes :name, :granblue_id, :element, :proficiency, :max_level, :max_skill_level,
                 :max_awakening_level, :limit, :rarity, :series, :uncap

        field :wiki_raw do |w|
          w.wiki_raw
        end

        field :game_raw_en do |w|
          w.game_raw_en
        end

        field :game_raw_jp do |w|
          w.game_raw_jp
        end
      end
    end
  end
end
