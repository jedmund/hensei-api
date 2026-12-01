# frozen_string_literal: true

# One draw the extension captured for a saved spark (GBF-329). Kept so the same
# draw, seen again from another tab or device or resent from a queue, is
# recognized and adds nothing.
class SparkDraw < ApplicationRecord
  belongs_to :saved_spark

  validates :points_after, numericality: { only_integer: true, greater_than_or_equal_to: 0 }
  validates :draw_count, numericality: { only_integer: true, greater_than: 0 }
  validates :digest, :observed_at, presence: true
end
