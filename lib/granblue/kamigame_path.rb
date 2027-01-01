# frozen_string_literal: true

module Granblue
  # A Kamigame page as stored in `kamigame`: its path under https://kamigame.jp/グラブル/,
  # decoded and without .html. Older pages are named (キャラクター/SSRネハン, 武器/SSR/リンネ,
  # 召喚石/SSR/アグニス); newer ones only have an ID (page/455039737711842824), which can't
  # be worked out from the item's name.
  module KamigamePath
    HOST = 'kamigame.jp/'
    ROOT = 'グラブル/'
    FOLDERS = { character: 'キャラクター', weapon: '武器', summon: '召喚石' }.freeze
    PAGE_FOLDER = 'page'
    # The ID on its own, as some were entered
    PAGE_ID = /\A\d{15,}\z/
    RARITIES = { 1 => 'R', 2 => 'SR', 3 => 'SSR' }.freeze
    PERCENT_ESCAPE = /%[0-9A-Fa-f]{2}/
    # The wiki's own template text, left where a page sets no link: {{{link_kamigame|VALUE}}}
    WIKI_TEMPLATE = /\A\{\{\{link_kamigame\|([^{}]*)\}\}\}\z/

    module_function

    # → the path of a pasted URL, or the given path tidied up. For model attributes.
    def normalize(value)
      return nil if value.nil?

      text = value.to_s.strip
      text = text.split(HOST, 2).last.sub(/[?#].*\z/, '') if text.include?(HOST)
      path = decode(text).strip.delete_prefix('/').delete_prefix(ROOT).delete_suffix('.html')
      path.match?(PAGE_ID) ? "#{PAGE_FOLDER}/#{path}" : path
    end

    # → the path for a link_kamigame value from gbf.wiki, which is a URL or a name from
    # before Kamigame's paths were stored in full (SSR/アグニス, SSRネハン, リンネ). nil when
    # it doesn't say which page it means.
    def from_wiki(value, type, rarity: nil)
      text = value.to_s.strip
      text = text[WIKI_TEMPLATE, 1].to_s if text.start_with?('{{{')
      path = normalize(text)
      return nil if path.blank?
      return path if path.start_with?("#{FOLDERS.fetch(type)}/", "#{PAGE_FOLDER}/")

      type == :character ? character_path(path) : item_path(path, type, rarity)
    end

    # A bare character name could be any version of the character, so it needs its rarity
    def character_path(name)
      match = name.match(%r{\A(SSR|SR|R)/?([^/]+)\z})
      match && "#{FOLDERS[:character]}/#{match[1]}#{match[2]}"
    end

    def item_path(name, type, rarity)
      match = name.match(%r{\A(?:(SSR|SR|R)/|(SSR|SR))?([^/]+)\z})
      prefix = match && (match[1] || match[2] || RARITIES[rarity])
      prefix && "#{FOLDERS.fetch(type)}/#{prefix}/#{match[3]}"
    end

    def decode(text)
      return text unless text.match?(PERCENT_ESCAPE)

      decoded = URI.decode_uri_component(text)
      decoded.valid_encoding? ? decoded : text
    rescue ArgumentError
      text
    end
    private_class_method :character_path, :item_path, :decode
  end
end
