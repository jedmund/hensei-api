# frozen_string_literal: true

require 'rails_helper'
require Rails.root.join('db/data/20261231110001_backfill_user_extension_versions')

RSpec.describe BackfillUserExtensionVersions do
  it 'starts the history with a recent version, and can run twice' do
    seen = 2.days.ago.change(usec: 0)
    recent = create(:user, last_extension_version: '61', last_extension_version_at: seen)
    create(:user, last_extension_version: '44', last_extension_version_at: 40.days.ago)
    create(:user, last_extension_version: 'junk', last_extension_version_at: seen)
    create(:user)

    2.times { described_class.new.up }

    expect(UserExtensionVersion.sole).to have_attributes(user: recent, version: '61', install_type: 'unknown',
                                                         first_seen_at: seen, last_seen_at: seen)
  end
end
