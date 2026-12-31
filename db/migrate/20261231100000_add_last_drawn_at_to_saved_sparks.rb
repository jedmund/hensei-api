# frozen_string_literal: true

# When the player last drew on a spark the extension builds. Saved sparks are
# listed by it: a Classic window runs a year, so neither its start nor whether
# it's still open says how recent the spark is.
class AddLastDrawnAtToSavedSparks < ActiveRecord::Migration[8.1]
  def change
    add_column :saved_sparks, :last_drawn_at, :datetime
  end
end
