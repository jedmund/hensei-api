# frozen_string_literal: true

# The collab a spark on the Collab pool was drawn on
class AddCollabEventToSavedSparks < ActiveRecord::Migration[8.1]
  def change
    add_reference :saved_sparks, :collab_event, type: :uuid, null: true, index: true,
                                                foreign_key: { to_table: :events, on_delete: :nullify }
  end
end
