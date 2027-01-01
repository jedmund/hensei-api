# frozen_string_literal: true

module Api
  module V1
    class WeaponsController < Api::V1::ApiController
      include IdResolvable
      include BatchPreviewable
      include ImageDownloadOptions

      # Everything create and update accept, in permit() form. The admin schema
      # (GET /admin/weapons/schema) publishes it as the writable fields, so the
      # editor's forms and the strong params come from one list.
      PERMITTED = [
        :granblue_id, :name_en, :name_jp, :rarity, :element, :proficiency, :series, :weapon_series_variant_id,
        :flb, :ulb, :transcendence, :extra, :extra_prerequisite, :limit,
        :min_hp, :max_hp, :max_hp_flb, :max_hp_ulb,
        :min_atk, :max_atk, :max_atk_flb, :max_atk_ulb,
        :max_level, :max_skill_level, :max_awakening_level, :max_exorcism_level,
        :release_date, :flb_date, :ulb_date, :transcendence_date,
        :wiki_en, :wiki_ja, :wiki_raw, :gamewith, :kamigame, :provisional,
        :recruits, :forged_from, :forge_chain_id, :forge_order, :collab_event_id,
        { nicknames_en: [], nicknames_jp: [], promotions: [], awakening_ids: [],
          element_variant_ids: {}, bullet_slots: [] }
      ].freeze

      before_action :set, only: %i[show download_image download_images download_status update raw fetch_wiki reparse]
      before_action :ensure_editor_role, only: %i[create update validate download_image download_images download_status fetch_wiki reparse
                                                  batch_preview raw]

      # GET /weapons/:id
      def show
        render json: WeaponBlueprint.render(@weapon, view: :full, source_dates: true)
      end

      # POST /weapons
      # Creates a new weapon record
      def create
        weapon = Weapon.new(with_wiki_fetch_date(weapon_params))

        if weapon.save
          render json: WeaponBlueprint.render(weapon, view: :full, source_dates: true), status: :created
        else
          render_validation_error_response(weapon)
        end
      end

      # PATCH/PUT /weapons/:id
      # Updates an existing weapon record
      def update
        if @weapon.update(with_wiki_fetch_date(update_params, @weapon))
          @weapon.reload
          render json: WeaponBlueprint.render(@weapon, view: :full, source_dates: true)
        else
          render_validation_error_response(@weapon)
        end
      end

      # GET /weapons/validate/:granblue_id
      # Validates that a granblue_id has accessible images on Granblue servers
      def validate
        granblue_id = params[:granblue_id]
        validator = WeaponImageValidator.new(granblue_id)

        response_data = {
          granblue_id: granblue_id,
          exists_in_db: validator.exists_in_db?
        }

        if validator.valid?
          render json: response_data.merge(
            valid: true,
            image_urls: validator.image_urls
          )
        else
          render json: response_data.merge(
            valid: false,
            error: validator.error_message
          )
        end
      end

      # POST /weapons/:id/download_image
      # Synchronously downloads a single image for a weapon
      def download_image
        size = validated_download_size(params[:size], Granblue::Downloaders::WeaponDownloader::SIZES)
        return unless size

        transformation = params[:transformation]
        force = params[:force] == true

        # Validate transformation for weapons (none, 02, 03)
        valid_transformations = [nil, '', '02', '03']
        if transformation.present? && valid_transformations.exclude?(transformation)
          return render json: { error: 'Invalid transformation. Must be one of: 02, 03 (or empty for base)' }, status: :unprocessable_content
        end

        # Build variant ID - weapons don't have suffix for base
        variant_id = transformation.present? ? "#{@weapon.granblue_id}_#{transformation}" : @weapon.granblue_id

        begin
          downloader = Granblue::Downloaders::WeaponDownloader.new(
            @weapon.granblue_id,
            storage: :s3,
            force: force,
            verbose: true
          )

          # Call the download_variant method directly for a single variant/size
          downloader.send(:download_variant, variant_id, size)

          render json: {
            success: true,
            weapon_id: @weapon.id,
            granblue_id: @weapon.granblue_id,
            size: size,
            transformation: transformation,
            message: 'Image downloaded successfully'
          }
        rescue StandardError => e
          Rails.logger.error "[WEAPONS] Image download error for #{@weapon.id}: #{e.message}"
          render json: { success: false, error: e.message }, status: :internal_server_error
        end
      end

      # POST /weapons/:id/download_images
      # Triggers async image download for a weapon
      def download_images
        force = params.dig(:options, :force) == true
        size = validated_download_size(params.dig(:options, :size) || 'all',
                                       Granblue::Downloaders::WeaponDownloader::SIZES, allow_all: true)
        return unless size

        # Element variant ids become image filenames; rows saved before they
        # were validated are refused here rather than in the job
        unless Weapon.valid_element_variant_ids?(@weapon.element_variant_ids)
          return render json: { error: 'Weapon has invalid element variant ids' }, status: :unprocessable_content
        end

        Rails.logger.info "[WEAPONS] Enqueueing download_images for #{@weapon.id} " \
                          "(granblue_id=#{@weapon.granblue_id}, force=#{force}, size=#{size}, " \
                          "element_changeable=#{Weapon.element_changeable?(@weapon)})"

        # Queue the download job
        DownloadWeaponImagesJob.perform_later(
          @weapon.id,
          force: force,
          size: size
        )

        # Set initial status
        DownloadWeaponImagesJob.update_status(
          @weapon.id,
          'queued',
          progress: 0,
          images_downloaded: 0
        )

        render json: {
          status: 'queued',
          weapon_id: @weapon.id,
          granblue_id: @weapon.granblue_id,
          message: 'Image download job has been queued'
        }, status: :accepted
      end

      # GET /weapons/:id/download_status
      # Returns the status of an image download job
      def download_status
        status = DownloadWeaponImagesJob.status(@weapon.id)

        Rails.logger.info "[WEAPONS] download_status for #{@weapon.id}: #{status[:status]} " \
                          "(progress=#{status[:progress]}, downloaded=#{status[:images_downloaded]}, " \
                          "total=#{status[:images_total]}, error=#{status[:error]})"

        render json: status.merge(
          weapon_id: @weapon.id,
          granblue_id: @weapon.granblue_id
        )
      end

      # GET /weapons/:id/raw
      # Returns raw wiki and game data for database viewing
      def raw
        render json: WeaponBlueprint.render(@weapon, view: :raw)
      end

      # GET /weapons/element_variants
      # Returns the variant-ID map for every element-changeable weapon.
      # Consumed by the extension to fall back to base images when a game
      # variant thumbnail is missing from the image bucket.
      def element_variants
        weapons = Weapon
                  .joins(:weapon_series)
                  .where(weapon_series: { element_changeable: true })
                  .where.not(element_variant_ids: nil)
        render json: WeaponBlueprint.render(weapons, view: :variants)
      end

      # POST /weapons/batch_preview
      # Fetches wiki data and suggestions for multiple wiki page names
      def batch_preview
        wiki_pages = params[:wiki_pages]
        wiki_data = params[:wiki_data] || {}

        unless wiki_pages.is_a?(Array) && wiki_pages.any?
          return render json: { error: 'wiki_pages must be a non-empty array' }, status: :unprocessable_content
        end

        # Limit to 10 pages
        wiki_pages = wiki_pages.first(10)

        results = wiki_pages.map do |wiki_page|
          process_wiki_preview(wiki_page, :weapon, wiki_raw: wiki_data[wiki_page])
        end

        render json: { results: results }
      end

      # POST /weapons/:id/fetch_wiki
      # Fetches the weapon's wiki sources into the stored sources, then rebuilds its skills from
      # them (the weapon-skill build).
      def fetch_wiki
        return render json: { error: 'No wiki page configured for this weapon' }, status: :unprocessable_content if @weapon.wiki_en.blank?

        begin
          # The reparse below builds the weapon; the save mustn't queue a second build.
          Weapon.without_skill_build { Granblue::WikiFetcher.new.fetch_and_store(@weapon) }
        rescue Granblue::WikiError => e
          return render json: { error: "Failed to fetch wiki data: #{e.message}" }, status: :bad_gateway
        rescue StandardError => e
          Rails.logger.error "[WEAPONS] Wiki fetch error for #{@weapon.id}: #{e.message}"
          return render json: { error: "Failed to fetch wiki data: #{e.message}" }, status: :bad_gateway
        end

        begin
          Granblue::EntityReparser.new(@weapon).reparse
        rescue StandardError => e
          Rails.logger.error "[WEAPONS] Skill build error after wiki fetch for #{@weapon.id}: #{e.message}"
          return render json: { error: "Fetched the wiki page, but rebuilding skills failed: #{e.message}" },
                        status: :internal_server_error
        end
        render json: WeaponBlueprint.render(@weapon.reload, view: :raw)
      end

      # POST /weapons/:id/reparse
      # Rebuilds the weapon's skills from its stored wiki sources (the weapon-skill build);
      # refetch=true fetches fresh sources first.
      def reparse
        Granblue::EntityReparser.new(@weapon, refetch: params[:refetch] == 'true').reparse
        render json: WeaponBlueprint.render(@weapon.reload, view: :full, source_dates: true)
      rescue Granblue::WikiFetcher::MissingPageError, Granblue::EntityReparser::MissingWikiRawError,
             WeaponSkills::BuildLock::Busy => e
        render json: { error: e.message }, status: :unprocessable_content
      rescue Granblue::WikiError => e
        render json: { error: "Failed to fetch wiki data: #{e.message}" }, status: :bad_gateway
      rescue StandardError => e
        Rails.logger.error "[WEAPONS] Reparse error for #{@weapon.id}: #{e.message}"
        render json: { error: "Failed to re-parse: #{e.message}" }, status: :internal_server_error
      end

      private

      def set
        @weapon = find_by_any_id(Weapon, params[:id])
        render_not_found_response('weapon') unless @weapon
      end

      # The edit form sends back the wikitext it loaded, so a blank wiki_raw means
      # it failed to load, not a deliberate clear: keep the stored text.
      def update_params
        attrs = weapon_params
        return attrs unless attrs.key?(:wiki_raw)

        attrs[:wiki_raw].blank? && @weapon.source_sha256(:wiki_raw) ? attrs.except(:wiki_raw) : attrs
      end

      def weapon_params
        params.expect(weapon: [*PERMITTED])
      end
    end
  end
end
