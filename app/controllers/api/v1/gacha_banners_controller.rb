# frozen_string_literal: true

module Api
  module V1
    # Receives the game's banner rates from script/fetch_gacha_rates.rb. It
    # authenticates with GACHA_RATES_TOKEN; without one, the endpoint is off.
    class GachaBannersController < ApiController
      skip_before_action :current_user
      before_action :authenticate_fetcher

      rescue_from GachaSimulation::ValidationError do |error|
        render json: { error: error.message }, status: :unprocessable_content
      end

      def create
        payload = JSON.parse(request.raw_post)
        result = GachaSimulation::BannerImport.call(payload)
        Rails.logger.info("gacha banner=#{result['game_id']} items=#{result['items']} unmatched=#{result['unmatched']}")
        render json: result, status: :created
      rescue JSON::ParserError
        render json: { error: 'Expected JSON' }, status: :bad_request
      end

      # Adds a unit the banner has and the catalogue doesn't, from its Journal
      # page (see GachaSimulation::UnitImport)
      def unit
        body = JSON.parse(request.raw_post)
        raise GachaSimulation::ValidationError, 'Expected a unit' unless body.is_a?(Hash)

        result = GachaSimulation::UnitImport.call(body['kind'], body['data'])
        Rails.logger.info("gacha unit=#{result['id']} kind=#{body['kind']} status=#{result['status']}")
        render json: result, status: result['status'] == 'created' ? :created : :ok
      rescue JSON::ParserError
        render json: { error: 'Expected JSON' }, status: :bad_request
      end

      # Whether a curator asked for the game's banner to be read again (see
      # GachaSimulation::Refresh)
      def refetch
        render json: { requested_at: GachaSimulation::Refresh.refetch_requested_at&.iso8601(3) }
      end

      private

      def authenticate_fetcher
        expected = ENV['GACHA_RATES_TOKEN'].presence
        return head :not_found unless expected

        provided = request.authorization.to_s.delete_prefix('Bearer ')
        head :unauthorized unless ActiveSupport::SecurityUtils.secure_compare(provided, expected)
      end
    end
  end
end
