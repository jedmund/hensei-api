# frozen_string_literal: true

class AppUpdate < ApplicationRecord
  # The Update button in extension builds up to this one opens a store page
  # that doesn't exist, so their alert has to say where to go instead
  LAST_BUILD_WITH_DEAD_LINK = 61
  INSTALL_PAGE = 'granblue.team/extension'

  # The version to tell an extension copy about, given the version it sent.
  # Builds before 44 don't send one. Old builds show this text as is and compare
  # it number by number, so the period after the version has to stay.
  def version_for(extension_version)
    return version unless update_type == 'extension' && version.present?
    return version if extension_version.to_i > LAST_BUILD_WITH_DEAD_LINK

    "#{version}. Get it at #{INSTALL_PAGE}"
  end
end
