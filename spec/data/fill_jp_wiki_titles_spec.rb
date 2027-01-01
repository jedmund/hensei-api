# frozen_string_literal: true

require 'rails_helper'
require Rails.root.join('db/data/20270101120001_fill_jp_wiki_titles')

RSpec.describe FillJpWikiTitles do
  subject(:migration) { described_class.new }

  before { allow(migration).to receive(:say) }

  # update_column skips the model's normalization, leaving the values as production has them
  def weapon(granblue_id, wiki_ja)
    create(:weapon, granblue_id: granblue_id).tap { |row| row.update_column(:wiki_ja, wiki_ja) }
  end

  it 'fills empty titles and keeps the ones already set, rerunnably' do
    empty = weapon('1040410100', nil)
    set = weapon('1040712800', '武器/別の武器 (SSR)')
    summon = create(:summon, granblue_id: '2040033000', wiki_ja: '')

    2.times { migration.up }

    expect(empty.reload.wiki_ja).to eq('武器/ファイア・オブ・プロメテウス (SSR)')
    expect(set.reload.wiki_ja).to eq('武器/別の武器 (SSR)')
    expect(summon.reload.wiki_ja).to eq('召喚石/オケアノス (SSR)')
  end

  it 'takes the title out of malformed values' do
    series = weapon('1049999900', '{{{link_jpwiki|武器概要/オメガウェポン}}}')
    null = weapon('1049999800', 'NULL')

    migration.up

    expect(series.reload.wiki_ja).to eq('武器概要/オメガウェポン')
    expect(null.reload.wiki_ja).to be_nil
  end
end
