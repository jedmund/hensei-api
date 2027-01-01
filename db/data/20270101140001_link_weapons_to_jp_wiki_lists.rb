# frozen_string_literal: true

# Links the remaining weapons and summons to gbf-wiki.com, and corrects wrong weapon titles,
# from data/jp_wiki_titles_from_lists.json: { table: [{ granblue_id, from, to }] }.
#
# The wiki's list pages name each row's image after the item's game ID, so rows are matched
# by ID. A weapon gets its own page where the list links to one; else its set's page
# (武器概要/…), or for a リビルド or 再誕 weapon the page of the one it's made from; else the
# rarity list it appears on (武器SR). R and SR summons get their list page (召喚石SR).
#
# "from" is the title the row must still hold (null = blank), so titles an editor has
# changed since are kept. updated_at is set too, because the admin list's ETag keys on it.
# Rerunnable.
class LinkWeaponsToJpWikiLists < ActiveRecord::Migration[8.1]
  TABLES = %w[weapons summons].freeze

  def up
    titles = JSON.parse(Rails.root.join('data/jp_wiki_titles_from_lists.json').read)
    TABLES.each do |table|
      rows = Class.new(ActiveRecord::Base) { self.table_name = table }
      entries = titles.fetch(table).index_by { |entry| entry['granblue_id'] }
      changed = rows.where(granblue_id: entries.keys).pluck(:id, :granblue_id, :wiki_ja).count do |id, granblue_id, title|
        entry = entries.fetch(granblue_id)
        next false unless Granblue::JpWikiTitle.normalize(title).presence == entry['from']

        rows.where(id: id).update_all(wiki_ja: entry['to'], updated_at: Time.current)
      end
      say "#{table}: #{changed} titles set"
    end
  end

  def down
    # Nothing to undo: the titles stay correct, and editors may have changed them.
  end
end
