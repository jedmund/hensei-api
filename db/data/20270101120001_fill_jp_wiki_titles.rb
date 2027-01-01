# frozen_string_literal: true

# Fills empty gbf-wiki.com titles (wiki_ja) on weapons and summons from
# data/jp_wiki_titles.json: granblue_id => title. Each title is the one the stored page was
# fetched with (built from name_jp and the rarity), kept only where that page is headed
# with the item's name and isn't another item's of the same name. Titles already set are
# kept. R and SR summons share list pages, so they have none.
#
# Some weapons hold the wiki's template text ({{{link_jpwiki|武器概要/オメガウェポン}}}) or
# the word NULL; those keep the title inside it, or become empty.
#
# updated_at is set too, because the admin list's ETag keys on it. Rerunnable.
class FillJpWikiTitles < ActiveRecord::Migration[8.1]
  TABLES = %w[weapons summons].freeze

  def up
    titles = JSON.parse(Rails.root.join('data/jp_wiki_titles.json').read)
    TABLES.each do |table|
      rows = Class.new(ActiveRecord::Base) { self.table_name = table }
      fixed = fix_malformed(rows)
      filled = titles.fetch(table).sum do |granblue_id, title|
        rows.where(granblue_id: granblue_id, wiki_ja: [nil, ''])
            .update_all(wiki_ja: title, updated_at: Time.current)
      end
      say "#{table}: #{filled} filled, #{fixed} malformed values fixed"
    end
  end

  def down
    # Nothing to undo: the titles stay correct, and editors may have changed them.
  end

  private

  def fix_malformed(rows)
    rows.where("wiki_ja = 'NULL' OR wiki_ja LIKE '{{{%'").pluck(:id, :wiki_ja).each do |id, value|
      title = value == 'NULL' ? nil : Granblue::JpWikiTitle.normalize(value)
      rows.where(id: id).update_all(wiki_ja: title, updated_at: Time.current)
    end.size
  end
end
