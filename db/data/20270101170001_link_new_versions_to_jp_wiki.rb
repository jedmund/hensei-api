# frozen_string_literal: true

# Gives eight characters their own gbf-wiki.com page (GBF-285). The Holiday versions had no title or
# the base character's; the other four had a title without its version suffix, which has no page.
# The Holiday pages and Mapra's were checked on 2027-01-01 to carry the character's game id; the
# other three titles come from the pages' URLs. A title someone has set since is kept.
class LinkNewVersionsToJpWiki < ActiveRecord::Migration[8.1]
  # granblue_id => [wrong title, own title]
  TITLES = {
    '3040683000' => ['イド (SSR)', 'イド (SSR)リミテッドバージョン'],
    '3040687000' => ['ラー (SSR)', 'ラー (SSR)クリスマスバージョン'],
    '3040688000' => ['ヴァイト (SSR)', 'ヴァイト (SSR)クリスマスバージョン'],
    '3040689000' => ['ネハン (SSR)', 'ネハン (SSR)クリスマスバージョン'],
    '3040690000' => ['クビラ (SSR)', 'クビラ (SSR)クリスマスバージョン'],
    '3040691000' => ['マプラ (SSR)', 'マプラ (SSR)リミテッドバージョン'],
    '3040693000' => ['ベルメルヴォルク (SSR)', 'ベルメルヴォルク (SSR)リミテッドバージョン'],
    '3040694000' => ['マカラ (SSR)', 'マカラ (SSR)ニューイヤーバージョン']
  }.freeze

  def up
    updated = TITLES.sum do |granblue_id, (wrong, title)|
      Character.where(granblue_id: granblue_id, wiki_ja: [nil, '', wrong]).update_all(wiki_ja: title)
    end
    say "characters.wiki_ja: #{updated} updated"
  end

  def down
    # Nothing to undo: the old titles were blank, the base character's or had no page.
  end
end
