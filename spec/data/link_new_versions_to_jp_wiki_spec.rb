# frozen_string_literal: true

require 'rails_helper'
require Rails.root.join('db/data/20270101170001_link_new_versions_to_jp_wiki')

RSpec.describe LinkNewVersionsToJpWiki do
  def character(granblue_id, wiki_ja)
    Character.without_skill_build do
      record = Character.find_by(granblue_id: granblue_id) || create(:character, granblue_id: granblue_id)
      record.tap { |c| c.update_columns(wiki_ja: wiki_ja) }
    end
  end

  def run
    described_class.new.tap { |m| m.verbose = false }.up
  end

  it 'replaces a blank title and the base character title' do
    veight = character('3040688000', nil)
    nehan = character('3040689000', 'ネハン (SSR)')

    2.times { run }

    expect(veight.reload.wiki_ja).to eq('ヴァイト (SSR)クリスマスバージョン')
    expect(nehan.reload.wiki_ja).to eq('ネハン (SSR)クリスマスバージョン')
  end

  it 'adds the version suffix to a title that has no page' do
    makara = character('3040694000', 'マカラ (SSR)')

    run

    expect(makara.reload.wiki_ja).to eq('マカラ (SSR)ニューイヤーバージョン')
  end

  it 'keeps a title someone has set since' do
    kumbhira = character('3040690000', 'クビラ (SSR)別バージョン')

    run

    expect(kumbhira.reload.wiki_ja).to eq('クビラ (SSR)別バージョン')
  end
end
