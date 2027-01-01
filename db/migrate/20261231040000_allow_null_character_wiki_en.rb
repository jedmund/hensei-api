# frozen_string_literal: true

# The editor sends a blank link as null, which failed the NOT NULL constraint when a
# character had no gbf.wiki page yet. Weapons and summons already store a blank as NULL.
class AllowNullCharacterWikiEn < ActiveRecord::Migration[8.1]
  def change
    change_column_null :characters, :wiki_en, true
    change_column_default :characters, :wiki_en, from: '', to: nil
  end
end
