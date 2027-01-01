# frozen_string_literal: true

require 'rails_helper'
require Rails.root.join('db/data/20270101150001_swap_midsummers_repose_and_flowering_twilight')

RSpec.describe SwapMidsummersReposeAndFloweringTwilight do
  subject(:migration) { described_class.new }

  before { allow(migration).to receive(:say) }

  it 'gives each weapon its own Japanese name and links, rerunnably' do
    repose = create(:weapon, granblue_id: '1040024800', **described_class::TWILIGHT)
    twilight = create(:weapon, granblue_id: '1040422000', **described_class::REPOSE)

    2.times { migration.up }

    expect(repose.reload).to have_attributes(described_class::REPOSE)
    expect(twilight.reload).to have_attributes(described_class::TWILIGHT)
    expect(repose.pg_search_document.content).to include('盛夏と休息の剣')
  end

  it 'keeps a value an editor has changed' do
    repose = create(:weapon, granblue_id: '1040024800', **described_class::TWILIGHT, gamewith: '999999')

    migration.up

    expect(repose.reload).to have_attributes(name_jp: '盛夏と休息の剣', gamewith: '999999')
  end
end
