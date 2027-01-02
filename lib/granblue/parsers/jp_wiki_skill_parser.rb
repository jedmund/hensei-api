# frozen_string_literal: true

require 'nokogiri'

module Granblue
  module Parsers
    # Parses Japanese skill text out of a cached gbf-wiki.com page (wiki_raw_jp).
    # The page is PukiWiki HTML; skill data lives in <table class="style_table">
    # rows under 奥義 / アビリティ / サポート section headers. Returns a flat,
    # ordered structure aligned positionally to the in-game ability slots, which
    # the EN-built graph joins onto by position.
    #
    # Pages come in two layouts:
    #   - older pages put every section in one table. A section's first row leads with
    #     its label cell (奥義 / アビリティ / サポート, spanning the section's rows) and
    #     names the columns: アビリティ | 名称 | 習得Lv | +Lv | 使用間隔 | 効果時間 | 効果;
    #   - newer pages give each section its own table: a title row (奥義 / アビリティ /
    #     サポートアビリティ), usually followed by a header row of columns only, with no
    #     効果時間: 名称 | 習得Lv | +Lv | 使用間隔 | 効果.
    # Data rows never repeat the label cell, so a skill's row has the header's columns from
    # 名称 on: 6 on older pages, where 習得Lv, +Lv and 使用間隔 are the second to fourth
    # (whatever the header says), and usually 5 on newer ones, read by the header's names.
    #
    # An ability that starts a skill slot carries :cooldown (CharacterSkills::JpLocalizer
    # groups the rows after it, its transforms, into the slot):
    #   - on older pages, a row with all six columns starts a slot (a transform's row is
    #     shorter: a rowspan drops its leading cells);
    #   - on newer pages, a row starts a slot when it has its own 習得Lv and its levels
    #     differ from the slot's first row. A transform shares its base's levels, through a
    #     rowspan or by repeating them, while two skills can share a rowspanned 使用間隔.
    class JpWikiSkillParser
      # A header row's label cell names its section anywhere in the text (グランゴッドカイザー
      # 搭乗時アビリティ); サポートアビリティ is a support section.
      SECTION_LABELS = { /サポート/ => :support, /アビリティ/ => :ability, /奥義/ => :ougi }.freeze
      # A newer page's title row is exactly the section's name.
      TITLE_ROW = /\A(?:奥義|アビリティ|サポート(?:アビリティ)?)\z/
      # A stance's own charge attack label: 奥義(星薙の型).
      STANCE_OUGI = /\A奥義[(（].+[)）]\z/
      NAME_COLUMN = '名称'
      # A newer page's ability columns, for a table with a title row but no header row.
      NEWER_ABILITY_COLUMNS = 5
      # An older page's ability row: 名称, 習得Lv, +Lv, 使用間隔, 効果時間, 効果.
      OLDER_ABILITY_COLUMNS = 6
      DURATION_COLUMN = '効果時間'
      # An older page's column positions (from 名称). A newer page's come from its header
      # row, which some tables trim (no +Lv); without one, they're these.
      COLUMNS = { '習得Lv' => 1, '+Lv' => 2, '使用間隔' => 3 }.freeze
      STOP_MARKERS = /フレーバーテキスト|加入方法|上限解放素材|リミットボーナス/
      # PukiWiki's text for an attached image that hasn't been uploaded (a skill icon).
      MISSING_ATTACHMENT = '[添付]'
      # Link abilities share one rowspanned 使用間隔 cell (3ターン(リンクアビリティ)), but
      # each is its own skill.
      LINK_ABILITY = 'リンクアビリティ'
      # An upgraded skill's own row: its base's name with + or ++ (ノーブルブラッド++), or
      # with a ・-joined word (エメス → エメス・ファミリア, one slot in game).
      UPGRADE_SUFFIX = /\A(?:\+{1,2}|・\S+)\z/

      # A data row: its own cells' text, and the row with rowspanned cells from the rows
      # above filled in (inherited: the indexes that came from above).
      Row = Struct.new(:cells, :images, :filled, :inherited, keyword_init: true)

      def initialize(record)
        @record = record
      end

      def parse
        body = document&.at_css('div#body')
        return empty_result if body.nil?

        @result = empty_result
        @section = nil
        @columns = nil
        body.css('table.style_table').each { |table| parse_table(table) }
        @result
      end

      private

      def document
        return @document if defined?(@document)

        @document = @record.wiki_raw_jp.present? ? Nokogiri::HTML(@record.wiki_raw_jp) : nil
      end

      # Sections carry on across tables (an older page's one table, or a newer page's
      # title, header and data split), but rowspans don't.
      def parse_table(table)
        carry = {}
        table.css('tr').each do |tr|
          raw = tr.css('th,td')
          cells = raw.map { |cell| clean_cell(cell) }
          if section_row?(cells)
            carry = {}
          elsif labeled_ougi?(raw, cells)
            start_section(:ougi, nil)
            carry = {}
            add_entry(Row.new(cells: cells.drop(1)))
          elsif @section && cells.first.present?
            row = fill(raw, cells, carry)
            row.images = tr.css('img').filter_map { |img| img['alt'] }
            add_entry(row)
          end
        end
      end

      # Starts (or ends) a section when the row is a title, header or stop row.
      def section_row?(cells)
        if (label = title_row(cells))
          start_section(label, label == :ability ? NEWER_ABILITY_COLUMNS : nil, newer: true, positions: COLUMNS)
        elsif cells.include?(NAME_COLUMN)
          label = header_section(cells) || @titled
          label = :support if mislabeled_support?(label, cells)
          newer = cells.exclude?(DURATION_COLUMN)
          # An older header without +Lv (Yuni) is read by its names too.
          by_name = newer || cells.exclude?('+Lv')
          start_section(label, label && column_count(cells), newer: newer, positions: by_name ? positions(cells) : COLUMNS)
        elsif cells.join.match?(STOP_MARKERS)
          start_section(nil, nil)
        else
          return false
        end
        true
      end

      # A charge attack row led by its own 奥義(…の型) label, under a header without one: a
      # character with two stances (Yuisis) has one label per stance.
      def labeled_ougi?(raw, cells)
        cells.size == 3 && raw.first['rowspan'] && cells.first.match?(STANCE_OUGI)
      end

      # A support table headed アビリティ (Lancelot): it has 習得Lv but no 使用間隔, which every
      # ability table has.
      def mislabeled_support?(label, cells)
        label == :ability && cells.include?('習得Lv') && cells.exclude?('使用間隔')
      end

      def start_section(section, columns, newer: false, positions: COLUMNS)
        @section = section
        @titled = section
        @columns = columns
        @newer = newer
        @positions = positions
        @base_levels = nil
        @slot_name = nil
      end

      # { column name => position in a data row }, counted from 名称.
      def positions(header)
        header.drop(header.index(NAME_COLUMN)).each_with_index.to_h.slice(*COLUMNS.keys)
      end

      def at(row, column)
        index = @positions[column]
        row.filled[index] if index
      end

      def clean_cell(cell)
        cell = cell.dup
        cell.css('script').remove
        cell.text.gsub(MISSING_ATTACHMENT, '').gsub(/\s+/, ' ').strip
      end

      # The row's cells with any rowspanned cells from earlier data rows in their places.
      def fill(raw, cells, carry)
        own = raw.zip(cells)
        filled = []
        inherited = []
        index = 0
        while own.any? || carry.any? { |at, (_, left)| at >= index && left.positive? }
          if (held = carry[index]) && held[1].positive?
            filled << held[0]
            inherited << index
            held[1] -= 1
          elsif own.any?
            cell, text = own.shift
            filled << text
            span = cell['rowspan'].to_i
            carry[index] = [text, span - 1] if span > 1
          end
          index += 1
        end
        Row.new(cells: cells, filled: filled, inherited: inherited)
      end

      # A newer page's section title row: one cell naming the section.
      def title_row(cells)
        section_for(cells.first) if cells.size == 1 && cells.first.match?(TITLE_ROW)
      end

      # An older page's header row leads with the section label before 名称; a newer
      # page's starts at 名称, and its section comes from the title row above.
      def header_section(cells)
        index = cells.index(NAME_COLUMN)
        section_for(cells.first) if index.positive?
      end

      def section_for(text)
        SECTION_LABELS.find { |pattern, _| text.to_s.match?(pattern) }&.last
      end

      # How many cells a skill's row has: the header's columns from 名称 on.
      def column_count(header)
        header.size - header.index(NAME_COLUMN)
      end

      def add_entry(row)
        cells = row.cells
        case @section
        when :ougi then @result[:ougi] << { name_jp: cells.first, effect_jp: cells.last }
        # 1-cell ability rows are option sub-skills with name+effect merged
        # into a single cell (no clean split) — skip rather than emit garbage.
        when :ability then @result[:abilities] << ability_entry(row) if cells.size >= 2
        when :support then @result[:support] << support_entry(cells)
        end
      end

      def ability_entry(row)
        entry = { name_jp: row.cells.first, effect_jp: row.cells.last, image_id: skill_image_id(row.images) }
        starts = (@newer ? starts_skill?(row) : starts_older_skill?(row)) && !upgrade?(row)
        @slot_name = row.cells.first if starts
        if starts || row.cells.size >= @columns.to_i
          entry[:unlock_level] = level_value(at(row, '習得Lv'))
          entry[:enhance_levels] = enhance_levels(at(row, '+Lv'))
        end
        entry[:cooldown] = cooldown_value(at(row, '使用間隔')) if starts
        entry
      end

      # An older page's row with every column (usually six), or a link ability's row
      # (its own 習得Lv, under a shared link-ability 使用間隔).
      def starts_older_skill?(row)
        columns = @columns || OLDER_ABILITY_COLUMNS
        return true if row.cells.size >= columns

        row.filled.size >= columns && row.inherited.include?(@positions['使用間隔']) &&
          row.inherited.exclude?(@positions['習得Lv']) && at(row, '使用間隔').to_s.include?(LINK_ABILITY)
      end

      # A row for the current slot's skill once upgraded: the same name plus a suffix.
      def upgrade?(row)
        name = row.cells.first
        @slot_name.present? && name.start_with?(@slot_name) && name.delete_prefix(@slot_name).match?(UPGRADE_SUFFIX)
      end

      # A newer page's row with every column, its own 習得Lv, and levels other than the
      # current slot's.
      def starts_skill?(row)
        unlock = @positions['習得Lv']
        return false if @columns.nil? || row.filled.size < @columns || unlock.nil? || row.inherited.include?(unlock)

        levels = [at(row, '習得Lv'), at(row, '+Lv')]
        return false if levels == @base_levels && levels.last.to_s.match?(/\d/)

        @base_levels = levels
        true
      end

      def support_entry(cells)
        entry = { name_jp: cells.first, effect_jp: cells.last }
        if cells.size >= 4
          entry[:unlock_level] = level_value(cells[1])
          entry[:enhance_levels] = enhance_levels(cells[2])
        end
        entry
      end

      def skill_image_id(images)
        Array(images).filter_map { |alt| alt[/\A(\d+_\d+)\.png\z/, 1] }.first
      end

      def level_value(text)
        return if text.blank? || text.include?('初期')

        text[/Lv(\d+)/, 1]&.to_i
      end

      def enhance_levels(text)
        text.to_s.scan(/Lv(\d+)/).flatten.map(&:to_i)
      end

      def cooldown_value(text)
        text.to_s[/(\d+)ターン/, 1]&.to_i
      end

      def empty_result
        { ougi: [], abilities: [], support: [] }
      end
    end
  end
end
