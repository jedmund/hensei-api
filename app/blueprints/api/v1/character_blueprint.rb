# frozen_string_literal: true

module Api
  module V1
    class CharacterBlueprint < ApiBlueprint
      field :name do |c|
        {
          en: c.name_en,
          ja: c.name_jp
        }
      end

      fields :granblue_id, :character_id, :rarity,
             :element, :gender, :special, :season,
             :style_swap, :gender_variants

      field :style_name do |c|
        {
          en: c.style_name_en,
          ja: c.style_name_jp
        }
      end

      field :base_character do |c|
        base = c.base_character
        next nil unless base

        {
          id: base.id,
          granblue_id: base.granblue_id,
          name: {
            en: base.name_en,
            ja: base.name_jp
          }
        }
      end

      field :season_name do |c|
        c.season_name
      end

      field :series do |c|
        records = c.ordered_series_records
        if records.any?
          records.map do |cs|
            {
              id: cs.id,
              slug: cs.slug,
              name: {
                en: cs.name_en,
                ja: cs.name_jp
              }
            }
          end
        else
          # Legacy fallback for rows that haven't been migrated to the lookup table.
          c.series
        end
      end

      field :series_names do |c|
        c.series_names
      end

      field :uncap do |c|
        {
          flb: c.flb,
          ulb: c.ulb,
          transcendence: c.transcendence,
          max_transcendence_stage: c.max_transcendence_stage
        }
      end

      field :race do |c|
        [c.race1, c.race2].compact
      end

      field :proficiency do |c|
        [c.proficiency1, c.proficiency2].compact
      end

      view :preview do
        excludes :name, :character_id, :rarity, :element, :gender, :season,
                 :season_name, :series, :series_names, :uncap, :race, :proficiency,
                 :style_swap, :style_name, :base_character
      end

      # Minimal view for party list cards — just enough for image rendering.
      # Keep :element: null-element characters (e.g. Lyria, Gran/Djeeta) need it to
      # build the element-suffixed image filename in grid reps.
      view :list do
        excludes :name, :character_id, :rarity, :gender, :season,
                 :season_name, :series, :series_names, :uncap, :race, :proficiency,
                 :style_name, :base_character
      end

      SOURCE_DATES = ->(_field, _character, options) { options[:source_dates] }

      view :full do
        include_view :stats
        include_view :rates
        include_view :dates
        # Added from the game when a banner started, and not checked by an editor yet
        field :provisional
        # When the stored wikitext was fetched (EN gbf.wiki / JP gbf-wiki.com). Read from
        # `sources` (a query per character), so only when the character itself is rendered
        # (source_dates: true), not for each character nested in a party or collection.
        field :wiki_raw_fetched_at, if: SOURCE_DATES
        field :wiki_raw_jp_fetched_at, if: SOURCE_DATES

        field :awakenings do
          AwakeningBlueprint.render_as_hash(
            Awakening.where(object_type: 'Character').order(:order)
          )
        end

        field :nicknames do |c|
          {
            en: c.nicknames_en,
            ja: c.nicknames_jp
          }
        end

        field :wiki do |c|
          {
            en: c.wiki_en,
            ja: c.wiki_ja
          }
        end

        fields :gamewith, :kamigame

        field :style_swaps do |c|
          next [] if c.style_swap? || c.granblue_id.blank?

          variants = if c.association(:style_swap_variants).loaded?
                       c.style_swap_variants.reject { |s| s.id == c.id }
                     else
                       c.style_swaps
                     end

          variants.map do |swap|
            {
              id: swap.id,
              granblue_id: swap.granblue_id,
              name: {
                en: swap.name_en,
                ja: swap.name_jp
              },
              style_name: {
                en: swap.style_name_en,
                ja: swap.style_name_jp
              }
            }
          end
        end

        # Reads the preloaded association (see Character::SKILL_GRAPH_PRELOAD);
        # callers rendering this view must preload to avoid N+1s.
        field :skills do |c|
          CharacterSkillBlueprint.render_as_hash(c.character_skills)
        end

        # Edges between the skill versions serialized above (transforms_to /
        # option_of / form_counterpart). Kept as a flat list rather than nested
        # under each skill because form_counterpart links cross slots; `from`
        # and `to` reference version ids in the `skills` graph. Built from the
        # preloaded version `outgoing_links` (no per-character query).
        field :skill_links do |c|
          c.character_skills
           .flat_map(&:character_skill_versions)
           .flat_map(&:outgoing_links)
           .sort_by { |link| [link.relation, link.from_version_id, link.to_version_id] }
           .map { |link| { from: link.from_version_id, to: link.to_version_id, relation: link.relation } }
        end
      end

      # Separate view for recruitment info - only include when needed (e.g., character detail page)
      view :with_recruitment do
        include_view :full

        field :recruited_by do |c|
          weapon = Weapon.find_by(recruits: c.granblue_id)
          next nil unless weapon

          {
            id: weapon.id,
            granblue_id: weapon.granblue_id,
            name: {
              en: weapon.name_en,
              ja: weapon.name_jp
            },
            promotions: weapon.promotions,
            promotion_names: weapon.promotion_names
          }
        end
      end

      # Separate view for raw data - only used by dedicated endpoint
      view :raw do
        excludes :name, :granblue_id, :character_id, :rarity, :element, :gender, :special, :uncap, :race, :proficiency

        field :wiki_raw do |c|
          c.wiki_raw
        end

        field :game_raw_en do |c|
          c.game_raw_en
        end

        field :game_raw_jp do |c|
          c.game_raw_jp
        end
      end

      view :stats do
        field :hp do |c|
          {
            min_hp: c.min_hp,
            max_hp: c.max_hp,
            max_hp_flb: c.max_hp_flb,
            max_hp_ulb: c.max_hp_ulb,
            max_hp_transcendence: c.max_hp_transcendence
          }
        end

        field :atk do |c|
          {
            min_atk: c.min_atk,
            max_atk: c.max_atk,
            max_atk_flb: c.max_atk_flb,
            max_atk_ulb: c.max_atk_ulb,
            max_atk_transcendence: c.max_atk_transcendence
          }
        end
      end

      view :rates do
        fields :base_da, :base_ta

        field :ougi_ratio do |c|
          {
            ougi_ratio: c.ougi_ratio,
            ougi_ratio_flb: c.ougi_ratio_flb
          }
        end
      end

      view :dates do
        field :release_date
        field :flb_date
        field :ulb_date
        field :transcendence_date
      end
    end
  end
end
