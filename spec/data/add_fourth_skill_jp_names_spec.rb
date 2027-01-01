# frozen_string_literal: true

require 'rails_helper'

RSpec.describe 'AddFourthSkillJpNames' do
  let(:migration) do
    require Rails.root.join('db/data/20261122140000_add_fourth_skill_jp_names') unless defined?(AddFourthSkillJpNames)
    AddFourthSkillJpNames.new.tap { |m| m.verbose = false }
  end

  def character(granblue_id)
    Character.without_skill_build { create(:character, granblue_id: granblue_id) }
  end

  it "stores the fourth skill's name on every version of the slot" do
    sen = character('3040204000')

    migration.up

    expect(sen.reload.jp_skill_text['skills']).to eq([{ 'kind' => 'ability', 'position' => 4, 'name_jp' => '絶旋風' }])
  end

  it "names Makura's transform by its ordinal" do
    makura = character('3040441000')

    migration.up

    expect(makura.reload.jp_skill_text['skills'].map { |s| s.values_at('ordinal', 'name_jp') })
      .to eq([[1, '卯為転変'], [2, '卯為転変・跳']])
  end

  it 'skips characters that are not here and removes the text on down' do
    sen = character('3040204000')

    migration.up
    migration.down

    expect(sen.reload.jp_skill_text).to be_nil
  end
end
