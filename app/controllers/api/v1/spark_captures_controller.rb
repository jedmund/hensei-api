# frozen_string_literal: true

module Api
  module V1
    # Draws and spark points the extension reads from the game (GBF-329). Each
    # adds to the signed-in player's spark for its spark window, so only their
    # own sparks are ever touched.
    class SparkCapturesController < Api::V1::ApiController
      # A 10-part draw is one request; a queue sent after time offline can
      # hold many
      limit_requests 'spark-captures', to: 120, within: 1.minute, by: -> { current_user&.id || client_ip }

      before_action :restrict_access
      before_action :require_spark_capture

      rescue_from SparkCapture::Window::Invalid, SparkCapture::RecordDraw::Invalid do |error|
        render json: { message: error.message }, status: :unprocessable_content
      end

      # POST /sparks/draws
      def draw
        spark = SparkCapture::RecordDraw.new(
          user: current_user, window: window, points: draw_params[:points], count: draw_params[:count],
          items: Array(draw_params[:items]).map(&:to_h), observed_at: observed_at(draw_params[:observed_at])
        ).call

        render json: SavedSparkBlueprint.render(spark, root: :spark)
      end

      # POST /sparks/points
      def points
        reading = params.expect(points: %i[points observed_at])
        spark = SparkCapture::SyncPoints.new(
          user: current_user, window: window, points: reading[:points], observed_at: observed_at(reading[:observed_at])
        ).call

        render json: { spark: spark && SavedSparkBlueprint.render_as_hash(spark) }
      end

      private

      # The player turns this on in the extension or on the site; until then
      # nothing they draw is kept. The extension drops what this refuses.
      def require_spark_capture
        return if current_user.spark_capture?

        render json: { error: 'spark_capture_disabled' }, status: :forbidden
      end

      def window
        @window ||= begin
          given = params.expect(window: %i[gacha starts ends series_id series_number collaboration])
          SparkCapture::Window.new(gacha: given[:gacha], starts: given[:starts], ends: given[:ends],
                                   series_id: given[:series_id], series_number: given[:series_number],
                                   collaboration: given[:collaboration])
        end
      end

      def draw_params
        @draw_params ||= params.expect(draw: [:points, :count, :observed_at, { items: [%i[id type rarity moon]] }])
      end

      # When the extension saw it, which may be a while ago for a queued
      # draw. A time outside the window or ahead of the server is ignored.
      def observed_at(value)
        time = Time.zone.parse(value.to_s) if value.present?
        return Time.current if time.nil? || time > 5.minutes.from_now || time < window.starts_at

        time
      rescue ArgumentError
        Time.current
      end
    end
  end
end
