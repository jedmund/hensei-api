# frozen_string_literal: true

# Whether the extension builds sparks from the player's draws (GBF-329). Off
# until the player turns it on, in the extension or on the site.
class AddSparkCaptureToUsers < ActiveRecord::Migration[8.1]
  def change
    add_column :users, :spark_capture, :boolean, null: false, default: false
  end
end
