# frozen_string_literal: true

require 'rails_helper'
require Rails.root.join('db/data/20261130130000_add_collab_events')

RSpec.describe AddCollabEvents do
  subject(:migration) { described_class.new }

  let(:collab) { [GranblueEnums::PROMOTIONS[:Collab]] }
  let!(:shion) { create(:weapon, granblue_id: '1040027800', promotions: collab) }
  let!(:diablo) { create(:weapon, granblue_id: '1040619300', promotions: collab) }
  let!(:premium) { create(:weapon, granblue_id: '1040121200', promotions: [1, 10]) }

  before { allow(migration).to receive(:say) }

  it 'adds the collab events in JST and links their Collab-only weapons, rerunnably' do
    2.times { migration.up }

    expect(Event.collab.count).to eq(described_class::COLLABS.size)
    slime = Event.find_by!(wiki_en: 'That Time I Got Reincarnated as a Slime: Wedges of the Sky')
    expect(slime).to have_attributes(name_en: slime.wiki_en, status: 'approved',
                                     starts_at: Time.utc(2024, 11, 15, 8), ends_at: Time.utc(2024, 11, 27, 11, 59))
    expect([shion.reload, diablo.reload].map(&:collab_event)).to eq([slime, slime])
    expect(premium.reload.collab_event_id).to be_nil
  end

  it 'keeps an event editors already made' do
    existing = create(:event, kind: :collab, name_en: 'Slime', wiki_en: described_class::COLLABS.first.first)

    migration.up

    expect(existing.reload.name_en).to eq('Slime')
    expect(shion.reload.collab_event).to eq(existing)
  end
end
