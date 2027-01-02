# frozen_string_literal: true

require 'rails_helper'
require Rails.root.join('db/data/20270102110001_add_final_uncap_skill_jp_names')

RSpec.describe AddFinalUncapSkillJpNames do
  subject(:migration) { described_class.new }

  before { allow(migration).to receive(:say) }

  def skills(character) = Character.find(character.id).jp_skill_text['skills']

  it 'adds names beside the entries a character already has, rerunnably' do
    forte = create(:character, granblue_id: '3040086000')
    fourth = { 'kind' => 'ability', 'position' => 4, 'name_jp' => '天翔黒竜翼撃' }
    Source.put(forte, :jp_skill_text, { 'source' => 'GameWith', 'skills' => [fourth] })

    2.times { migration.up }

    expect(skills(forte)).to eq([fourth, { 'kind' => 'ougi', 'position' => 1, 'ordinal' => 2, 'name_jp' => '双覇戴天竜槍' }])
  end

  it 'creates the source for a character without one' do
    katzelia = create(:character, granblue_id: '3040166000')

    migration.up

    expect(skills(katzelia)).to eq([{ 'kind' => 'support', 'position' => 4, 'name_jp' => '皇帝の正位置' }])
  end

  it "keeps an existing entry's name for the same skill" do
    amira = create(:character, granblue_id: '3030065000')
    edited = { 'kind' => 'ougi', 'position' => 1, 'ordinal' => 2, 'name_jp' => '編集済み' }
    Source.put(amira, :jp_skill_text, { 'source' => 'editor', 'skills' => [edited] })

    migration.up

    expect(skills(amira)).to eq([edited])
  end
end
