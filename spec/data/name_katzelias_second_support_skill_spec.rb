# frozen_string_literal: true

require 'rails_helper'
require Rails.root.join('db/data/20270102120001_name_katzelias_second_support_skill')

RSpec.describe NameKatzeliasSecondSupportSkill do
  it 'adds the name beside the existing entries, rerunnably' do
    katzelia = create(:character, granblue_id: '3040166000')
    fourth = { 'kind' => 'support', 'position' => 4, 'name_jp' => '皇帝の正位置' }
    Source.put(katzelia, :jp_skill_text, { 'source' => 'GameWith', 'skills' => [fourth] })

    2.times { described_class.new.up }

    expect(Character.find(katzelia.id).jp_skill_text['skills'])
      .to eq([fourth, { 'kind' => 'support', 'position' => 2, 'name_jp' => '審判の吹奏' }])
  end
end
