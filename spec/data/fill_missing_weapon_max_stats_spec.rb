# frozen_string_literal: true

require 'rails_helper'
require Rails.root.join('db/data/20270102140001_fill_missing_weapon_max_stats')

RSpec.describe FillMissingWeaponMaxStats do
  it 'fills empty stats and leaves the ones that have a value' do
    sica = create(:weapon, granblue_id: '1040121300', max_hp: 0, max_hp_flb: nil, max_atk: 1234)

    2.times { described_class.new.up }

    expect(sica.reload).to have_attributes(max_hp: 279, max_hp_flb: 338, max_atk: 1234)
  end
end
