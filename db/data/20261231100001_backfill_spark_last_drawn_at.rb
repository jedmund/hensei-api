# frozen_string_literal: true

# Dates the sparks the extension already built by their last draw: the last
# captured draw, or the last reading of the points when it shows draws made
# after that. A spark with neither is dated by when it was made.
class BackfillSparkLastDrawnAt < ActiveRecord::Migration[8.1]
  def up
    # In SQL, so lock_version stays and an open spark maker page doesn't
    # conflict
    updated = exec_update(<<~SQL.squish)
      UPDATE saved_sparks
      SET last_drawn_at = COALESCE(
        CASE WHEN last_draw.points_after IS DISTINCT FROM saved_sparks.game_points
             THEN GREATEST(saved_sparks.game_points_at, last_draw.observed_at) END,
        last_draw.observed_at,
        saved_sparks.created_at
      )
      FROM saved_sparks AS sparks
      LEFT JOIN LATERAL (
        SELECT points_after, observed_at FROM spark_draws
        WHERE spark_draws.saved_spark_id = sparks.id
        ORDER BY observed_at DESC, created_at DESC LIMIT 1
      ) AS last_draw ON TRUE
      WHERE sparks.id = saved_sparks.id
        AND saved_sparks.game_spark_key IS NOT NULL
        AND saved_sparks.last_drawn_at IS NULL
    SQL
    say "Sparks dated by their last draw: #{updated}"
  end

  def down
    raise ActiveRecord::IrreversibleMigration
  end
end
