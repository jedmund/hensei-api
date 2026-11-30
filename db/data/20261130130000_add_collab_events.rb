# frozen_string_literal: true

# The collab events that had a Collab Draw (since the Slime collab, 2024-11),
# from their gbf.wiki pages (fetched 2026-11-30), each linked to the
# Collab-only weapons of its draw characters. Times are the wiki's, in JST.
# An event that already exists (by wiki page) is kept, so editors' changes
# win; a weapon is linked only while Collab is its only promotion.
class AddCollabEvents < ActiveRecord::Migration[8.1]
  JST = 'Asia/Tokyo'

  # [wiki page, starts (JST), ends (JST), Collab Draw weapons by granblue_id]
  COLLABS = [
    ['That Time I Got Reincarnated as a Slime: Wedges of the Sky', '2024-11-15 17:00', '2024-11-27 20:59',
     %w[1040027800 1040619300]], # Shion, Diablo
    ['Negima! Magister Negi Magi: An Epic to Span a Sky', '2025-02-04 17:00', '2025-02-16 20:59',
     %w[1040121200 1040028200]], # Setsuna Sakurazaki, Jack Rakan
    ['HUNTER × HUNTER: Skies × Of × Adventure', '2025-08-07 17:00', '2025-08-19 20:59',
     %w[1040621000 1040425100]], # Kurapika, Chrollo
    ['EVANGELION: Bonds of Phantasmal Blue', '2025-11-05 17:00', '2025-11-17 20:59',
     %w[1040122400 1040220500]], # Asuka & Unit 02, Kaworu & Mark.06
    ['Fullmetal Alchemist Brotherhood: The Blue Skies of Jannat', '2026-05-15 17:00', '2026-05-27 20:59',
     %w[1040621700 1040029600]], # Roy Mustang, Olivier Mira Armstrong
    ['BLEACH: Echoes in the Blue Hollow', '2026-07-22 17:00', '2026-08-03 20:59',
     %w[1040221500 1040918900]] # Nelliel Tu Odelschwanck, Toshiro Hitsugaya and Rangiku Matsumoto
  ].freeze

  def up
    COLLABS.each do |page, starts, ends, weapon_ids|
      event = Event.find_or_create_by!(wiki_en: page) do |e|
        e.name_en = page
        e.kind = :collab
        e.status = :approved
        e.starts_at = ActiveSupport::TimeZone[JST].parse(starts)
        e.ends_at = ActiveSupport::TimeZone[JST].parse(ends)
      end

      weapons = Weapon.where(granblue_id: weapon_ids, collab_event_id: nil).select(&:collab_only?)
      weapons.each { |weapon| weapon.update!(collab_event: event) }
      say "#{page}: #{weapons.size} of #{weapon_ids.size} weapons linked"
    end
  end

  def down
    # Nothing to undo: editors may have changed these events since.
  end
end
