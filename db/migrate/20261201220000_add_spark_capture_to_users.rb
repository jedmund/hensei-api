# frozen_string_literal: true

# Whether the extension builds sparks from the player's draws (GBF-329). On
# for everyone; the player can turn it off in the extension or on the site.
class AddSparkCaptureToUsers < ActiveRecord::Migration[8.1]
  def change
    add_column :users, :spark_capture, :boolean, null: false, default: true
  end
end
