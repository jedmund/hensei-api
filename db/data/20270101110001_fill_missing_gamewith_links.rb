# frozen_string_literal: true

# Fills empty gamewith IDs from data/gamewith_ids.json: granblue_id => GameWith article,
# matched by name and version against GameWith's list pages and article titles on
# 2027-01-01. Links already set are kept.
#
# Some weapons hold the wiki's template text ({{{link_gamewith|63681}}}) or the word NULL
# instead of an ID, which doesn't link anywhere; those keep the ID inside it, or become
# empty and can be filled.
#
# updated_at is set too, because the admin list's ETag keys on it. Rerunnable.
class FillMissingGamewithLinks < ActiveRecord::Migration[8.1]
  TABLES = %w[characters weapons summons].freeze

  def up
    ids = JSON.parse(Rails.root.join('data/gamewith_ids.json').read)
    TABLES.each do |table|
      rows = Class.new(ActiveRecord::Base) { self.table_name = table }
      fixed = fix_malformed(rows)
      filled = ids.fetch(table).sum do |granblue_id, article|
        rows.where(granblue_id: granblue_id, gamewith: [nil, ''])
            .update_all(gamewith: article, updated_at: Time.current)
      end
      say "#{table}: #{filled} filled, #{fixed} malformed values fixed"
    end
  end

  def down
    # Nothing to undo: the links stay correct, and editors may have changed them.
  end

  private

  def fix_malformed(rows)
    rows.where("gamewith <> '' AND gamewith !~ '^[0-9]+$'").pluck(:id, :gamewith).each do |id, value|
      rows.where(id: id).update_all(gamewith: value[/\d+/], updated_at: Time.current)
    end.size
  end
end
