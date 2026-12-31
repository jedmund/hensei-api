# frozen_string_literal: true

# The collab a collab-only weapon belongs to: its collab gacha only draws that
# collab's items (GBF-325)
class AddCollabEventToWeapons < ActiveRecord::Migration[8.1]
  def change
    add_reference :weapons, :collab_event, type: :uuid, null: true, index: true,
                                           foreign_key: { to_table: :events, on_delete: :nullify }
  end
end
