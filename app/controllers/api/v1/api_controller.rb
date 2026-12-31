# frozen_string_literal: true

module Api
  module V1
    class ApiController < ActionController::API
      ##### Doorkeeper
      include Doorkeeper::Rails::Helpers

      ##### Error reporting
      include SentryReportable

      ##### Rate limiting
      include RateLimited

      ##### Constants
      COLLECTION_PER_PAGE = 15
      SEARCH_PER_PAGE = 10
      # The web app requests at most 50 search results per page; a lower cap
      # than other listings makes bulk copies of the item database slower.
      SEARCH_MAX_PER_PAGE = 50
      MAX_PER_PAGE = 100
      MIN_PER_PAGE = 1
      UUID_FORMAT = /\A[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}\z/i

      ##### Errors
      # Catch-all for unhandled exceptions - log details and return 500
      # NOTE: Must be defined FIRST so it's checked LAST (Rails matches bottom-to-top)
      rescue_from StandardError do |e|
        Rails.logger.error "[500 Error] #{e.class}: #{e.message}"
        Rails.logger.error e.backtrace&.first(20)&.join("\n")
        report_unexpected_exception(e)
        render json: { error: 'Internal Server Error' }, status: :internal_server_error
      end

      rescue_from ActiveRecord::RecordInvalid, with: :render_unprocessable_entity_response
      rescue_from ActiveRecord::RecordNotDestroyed, with: :render_unprocessable_entity_response
      rescue_from ActiveRecord::RecordNotFound, with: :render_not_found_response_without_object
      rescue_from ActiveRecord::RecordNotSaved, with: :render_unprocessable_entity_response
      rescue_from ActiveRecord::RecordNotUnique, with: :render_unprocessable_entity_response
      rescue_from Api::V1::FavoriteAlreadyExistsError, with: :render_unprocessable_entity_response
      rescue_from Api::V1::NoJobProvidedError, with: :render_unprocessable_entity_response
      rescue_from Api::V1::TooManySkillsOfTypeError, with: :render_unprocessable_entity_response
      rescue_from Api::V1::IncompatibleWeaponForPositionError, with: :render_unprocessable_entity_response
      rescue_from Api::V1::UnauthorizedError, with: :render_unauthorized_response
      rescue_from ActionController::ParameterMissing, with: :render_unprocessable_entity_response

      # Collection errors
      rescue_from CollectionErrors::CollectionError do |e|
        render json: e.to_hash, status: e.http_status
      end

      # Crew errors
      rescue_from CrewErrors::CrewError do |e|
        render json: e.to_hash, status: e.http_status
      end

      # Party share errors
      rescue_from PartyShareErrors::PartyShareError do |e|
        render json: e.to_hash, status: e.http_status
      end

      rescue_from GranblueError do |e|
        render_error(e)
      end

      rescue_from Api::V1::GranblueError do |e|
        render_error(e)
      end

      ##### Hooks
      before_action :current_user
      before_action :default_content_type
      before_action :record_activity
      around_action :n_plus_one_detection, if: -> { Rails.env.development? }

      ##### Responders
      respond_to :json

      ##### Methods
      # Returns the latest version for each update type
      def version
        latest_updates = AppUpdate
                         .select('DISTINCT ON (update_type) update_type, version, updated_at')
                         .order(:update_type, updated_at: :desc)

        extension_version = request.headers['X-Extension-Version']
        result = latest_updates.to_h do |update|
          [update.update_type, { version: update.version_for(extension_version), updated_at: update.updated_at }]
        end

        render json: result
      end

      # Assign the current user if the request carries a Doorkeeper token
      # that is neither expired nor revoked
      def current_user
        @current_user ||= User.find(doorkeeper_token.resource_owner_id) if doorkeeper_token&.accessible?

        @current_user
      end

      # How stale last_seen_at may get: the Users section shows it to admins
      LAST_SEEN_INTERVAL = 5.minutes
      # The extension version is rewritten when it changes, else at most this often
      EXTENSION_VERSION_INTERVAL = 1.hour

      # Stamps the signed-in user's last_seen_at (admins see it in the Users
      # section) and the extension version from X-Extension-Version, in one
      # write, and keeps the version in the user's history. Most requests
      # write nothing.
      def record_activity
        return unless current_user

        changes = {}
        now = Time.current
        last_seen = current_user.last_seen_at
        changes[:last_seen_at] = now if last_seen.nil? || last_seen < now - LAST_SEEN_INTERVAL

        version = request.headers['X-Extension-Version'].presence
        version = nil unless UserExtensionVersion::FORMAT.match?(version)
        if version
          UserExtensionVersion.record(current_user, version: version,
                                                    install_type: request.headers['X-Extension-Install'])
          last_at = current_user.last_extension_version_at
          stale = last_at.nil? || last_at < now - EXTENSION_VERSION_INTERVAL
          if current_user.last_extension_version != version || stale
            changes[:last_extension_version] = version
            changes[:last_extension_version_at] = now
          end
        end
        return if changes.empty?

        # Request bookkeeping: skip the User callbacks and leave updated_at alone
        current_user.update_columns(changes) # rubocop:disable Rails/SkipsModelValidations
      rescue StandardError => e
        Rails.logger.warn "[record_activity] #{e.class}: #{e.message}"
      end

      def admin_mode
        @admin_mode ||= request.headers['X-Admin-Mode'] == 'true' if current_user&.admin? && request.headers['X-Admin-Mode']

        @admin_mode
      end

      def edit_key
        @edit_key ||= request.headers['X-Edit-Key'] if request.headers['X-Edit-Key']

        @edit_key
      end

      # Set the response content-type
      def content_type(content_type)
        response.headers['Content-Type'] = content_type
      end

      # Set the default response content-type
      def default_content_type
        content_type('application/json; charset=utf-8')
      end

      ### Error response methods
      def render_error(error)
        if error
          render action: 'errors', json: error.to_hash, status: error.http_status
        else
          render action: 'errors'
        end
      end

      def render_unprocessable_entity_response(exception)
        error_data = if exception.respond_to?(:to_hash)
                       exception.to_hash
                     elsif exception.is_a?(ActionController::ParameterMissing)
                       { message: exception.message, param: exception.param }
                     elsif exception.respond_to?(:message)
                       { message: exception.message }
                     else
                       exception
                     end

        render json: ErrorBlueprint.render_as_json(nil, errors: error_data),
               status: :unprocessable_content
      end

      def render_validation_error_response(object)
        render json: ErrorBlueprint.render_as_json(nil, errors: object.errors),
               status: :unprocessable_content
      end

      def render_not_found_response_without_object
        render json: ErrorBlueprint.render(nil,
                                           error: {
                                             message: 'Object could not be found',
                                             code: 'not_found'
                                           }), status: :not_found
      end

      def render_not_found_response(object)
        render json: ErrorBlueprint.render(nil, error: {
                                             message: "#{object.capitalize} could not be found",
                                             code: 'not_found'
                                           }), status: :not_found
      end

      def render_unauthorized_response
        render json: ErrorBlueprint.render_as_json(nil),
               status: :unauthorized
      end

      # Admin-only gate (role 9), e.g. user management.
      def ensure_admin_role
        return if current_user&.admin?

        Rails.logger.warn "[#{controller_name.upcase}] Unauthorized access attempt by user #{current_user&.id}"
        render json: { error: 'Unauthorized - Admin role required' }, status: :unauthorized
      end

      # Shared editor-role gate. Use as a before_action in any controller that
      # exposes editor-only actions; logs the controller name and user id on
      # rejection so unauthorized attempts are auditable.
      def ensure_editor_role
        return if current_user&.role && current_user.role >= 7

        Rails.logger.warn "[#{controller_name.upcase}] Unauthorized access attempt by user #{current_user&.id}"
        render json: { error: 'Unauthorized - Editor role required' }, status: :unauthorized
      end

      # Curator-role gate for staff picks; editors and admins pass too.
      def ensure_curator_role
        return if current_user&.curator?

        Rails.logger.warn "[#{controller_name.upcase}] Unauthorized access attempt by user #{current_user&.id}"
        render json: { error: 'Unauthorized - Curator role required' }, status: :unauthorized
      end

      # True when the current user may use editor-only options on public reads.
      def editor_role?
        current_user&.role.to_i >= 7
      end

      # True when the current user may read what editors read (curators can
      # see every event to pick teams for it, but can't change them).
      def curator_role?
        current_user&.curator? || false
      end

      def render_forbidden_response(message = 'Forbidden')
        render json: ErrorBlueprint.render(nil, error: {
                                             message: message,
                                             code: 'forbidden'
                                           }), status: :forbidden
      end

      private

      def restrict_access
        raise UnauthorizedError unless current_user
      end

      # Strong params can't deeply permit arbitrary nested JSON, so accept the
      # rich-text Tiptap doc by re-attaching the raw value (hash, string, or nil)
      # after the standard `permit` call.
      def permit_description(permitted, raw_params)
        return permitted unless raw_params.is_a?(ActionController::Parameters) || raw_params.is_a?(Hash)
        return permitted unless raw_params.key?(:description)

        value = raw_params[:description]
        permitted[:description] = value.is_a?(ActionController::Parameters) ? value.to_unsafe_h : value
        permitted
      end

      # Evoking Solomonis seal state on a grid weapon/summon update, when sent.
      # The model decides what's allowed (runs only, never on a starting slot).
      def seal_state_params(key)
        raw = params[key]
        return {} unless raw.is_a?(ActionController::Parameters) && raw.key?(:seal_state)

        raw.permit(:seal_state)
      end

      # Returns the requested page size within valid bounds
      # Falls back to default if not specified or invalid
      # Reads from X-Per-Page header
      def page_size(default = COLLECTION_PER_PAGE)
        per_page_header = request.headers['X-Per-Page']
        return default if per_page_header.blank?

        requested_size = per_page_header.to_i
        return default if requested_size <= 0

        requested_size.clamp(MIN_PER_PAGE, MAX_PER_PAGE)
      end

      # Returns the requested page size for search operations
      def search_page_size
        [page_size(SEARCH_PER_PAGE), SEARCH_MAX_PER_PAGE].min
      end

      # Returns a clamped page size from the `limit` query parameter
      def collection_page_size(default = 50)
        raw = params[:limit]
        return default if raw.blank?

        requested = raw.to_i
        return default if requested <= 0

        requested.clamp(MIN_PER_PAGE, MAX_PER_PAGE)
      end

      def n_plus_one_detection
        Prosopite.scan
        yield
      ensure
        Prosopite.finish
      end

      # Returns pagination metadata for will_paginate collections
      # @param collection [ActiveRecord::Relation] Paginated collection using will_paginate
      # @return [Hash] Pagination metadata with count, total_pages, and per_page
      def pagination_meta(collection)
        {
          count: collection.total_entries,
          total_pages: collection.total_pages,
          per_page: collection.limit_value || collection.per_page
        }
      end
    end
  end
end
