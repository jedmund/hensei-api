# frozen_string_literal: true

require 'rails_helper'
require Rails.root.join('db/data/20270102130001_link_weapons_to_differently_named_kamigame_pages')

RSpec.describe LinkWeaponsToDifferentlyNamedKamigamePages do
  it 'fills empty links and leaves existing ones alone' do
    awakened = create(:weapon, granblue_id: '1040003700', kamigame: nil)
    linked = create(:weapon, granblue_id: '1040607400', kamigame: '武器/SSR/既存')

    2.times { described_class.new.up }

    expect(awakened.reload.kamigame).to eq('武器/SSR/七星剣・白天')
    expect(linked.reload.kamigame).to eq('武器/SSR/既存')
  end

  it 'stores every link in the form the model keeps' do
    expect(described_class::LINKS.size).to eq(35)
    expect(described_class::LINKS.values).to all(satisfy { |path| Granblue::KamigamePath.normalize(path) == path })
  end
end
