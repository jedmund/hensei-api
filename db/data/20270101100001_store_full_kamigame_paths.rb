# frozen_string_literal: true

# Kamigame changed its URLs: character pages lost a folder (キャラクター/SSR/ネハン is now
# キャラクター/SSRネハン) and newer pages only have an ID (page/455039737711842824). kamigame
# now holds the whole path under /グラブル/, as events already did.
#
# data/kamigame_paths.json maps each stored value to its page, checked against Kamigame's
# sitemap and page titles on 2027-01-01. A null "to" means Kamigame has no page for the
# item; a null "from" is an item that had no link and gets one. A row is only mapped while it still holds the value that was checked; anything
# else (added or edited since) is converted by its format.
#
# updated_at is set too, because the admin list's ETag keys on it. Rerunnable: converted
# values no longer match.
class StoreFullKamigamePaths < ActiveRecord::Migration[8.1]
  TABLES = { 'characters' => :character, 'weapons' => :weapon, 'summons' => :summon }.freeze

  def up
    mapping = JSON.parse(Rails.root.join('data/kamigame_paths.json').read)
    TABLES.each do |table, type|
      rows = model(table)
      mapped = mapping.fetch(table).sum do |entry|
        rows.where(granblue_id: entry['granblue_id'], kamigame: entry['from'] || [nil, ''])
            .update_all(kamigame: entry['to'], updated_at: Time.current)
      end
      say "#{table}: #{mapped} mapped, #{convert_rest(rows, type)} converted by format"
    end
    fix_event_folders
  end

  def down
    raise ActiveRecord::IrreversibleMigration
  end

  private

  def model(table)
    Class.new(ActiveRecord::Base) { self.table_name = table }
  end

  def convert_rest(rows, type)
    rows.where.not(kamigame: [nil, '']).pluck(:id, :kamigame, :rarity).count do |id, value, rarity|
      path = Granblue::KamigamePath.from_wiki(value, type, rarity: rarity)
      next if path == value

      say "#{type} #{id}: #{value} -> #{path.inspect}", true
      rows.where(id: id).update_all(kamigame: path, updated_at: Time.current)
    end
  end

  # PrefixEventKamigamePaths put イベント/ before an Exo Crucible path that already had its folder
  def fix_event_folders
    wrong = 'イベント/神滅戦/'
    model('events').where('kamigame LIKE ?', "#{wrong}%").pluck(:id, :kamigame).each do |id, path|
      model('events').where(id: id).update_all(kamigame: path.delete_prefix('イベント/'), updated_at: Time.current)
    end
  end
end
