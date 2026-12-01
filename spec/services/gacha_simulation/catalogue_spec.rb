# frozen_string_literal: true

require 'rails_helper'

# What each catalogue item says about its collab (GBF-325): the spark maker
# offers one collab's items at a time.
RSpec.describe GachaSimulation::Catalogue do
  let(:collab) { create(:event, kind: :collab, name_en: 'BLEACH', starts_at: Time.utc(2026, 7, 22, 8)) }

  def item(record)
    described_class.load_items.find { |entry| entry['drawable_id'] == record.id }
  end

  it "names a collab-only weapon's collab" do
    weapon = create(:weapon, promotions: [10], collab_event: collab)

    expect(item(weapon)['collab']).to eq(
      'id' => collab.id, 'name' => { 'en' => 'BLEACH', 'ja' => collab.name_jp }, 'starts_at' => '2026-07-22T08:00:00Z'
    )
  end

  it 'leaves out an unlinked weapon, a summon and an unapproved collab' do
    weapon = create(:weapon, promotions: [1])
    summon = create(:summon, rarity: 3)
    collab.update!(status: :draft)
    linked = create(:weapon, promotions: [10], collab_event: collab)

    expect([item(weapon), item(summon), item(linked)].pluck('collab')).to all(be_nil)
  end
end
