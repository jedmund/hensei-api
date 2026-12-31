# frozen_string_literal: true

module Api
  module V1
    class UserBlueprint < ApiBlueprint
      # Lightweight view for embedding in party responses — just enough for avatar + link
      view :inline do
        fields :username, :display_name, :gender, :youtube
        field :avatar do |user|
          {
            picture: user.picture,
            element: user.element
          }
        end
      end

      view :minimal do
        fields :username, :display_name, :description, :language, :private, :gender, :theme, :role,
               :granblue_id, :show_gamertag, :wiki_profile, :youtube, :simple_portraits, :default_rep_view,
               :timezone, :support_summons_public
        # Return collection_privacy as integer (enum returns string by default)
        field :collection_privacy do |user|
          User.collection_privacies[user.collection_privacy]
        end
        field :avatar do |user|
          {
            picture: user.picture,
            element: user.element
          }
        end
        # Use preloaded active_crew_membership to avoid N+1
        field :gamertag, if: lambda { |_, user, _|
          user.show_gamertag && user.active_crew_membership&.crew&.gamertag.present?
        } do |user|
          user.active_crew_membership.crew.gamertag
        end
        field :crew_name, if: lambda { |_, user, _|
          user.show_gamertag && user.active_crew_membership&.crew&.name.present?
        } do |user|
          user.active_crew_membership.crew.name
        end
      end

      view :profile do
        include_view :minimal

        field :parties, if: ->(_fn, _obj, options) { options[:parties].length.positive? } do |_, options|
          PartyBlueprint.render_as_hash(options[:parties], view: :list, current_user: options[:current_user])
        end
      end

      view :token do
        fields :username, :display_name, :token, :email_verified
      end

      # Settings view includes all user data + email (only for authenticated user viewing own settings)
      view :settings do
        include_view :minimal
        fields :email, :email_verified, :import_weapons, :default_import_visibility,
               :last_extension_version, :last_extension_version_at, :spark_capture
        field :has_crew do |user|
          user.crew.present?
        end
        field :has_stored_edit_keys do |user|
          user.user_edit_keys.any?
        end
        field :has_password do |user|
          user.password?
        end
        field :password_prompt_dismissed do |user|
          user.password_prompt_dismissed_at.present?
        end
        field :wiki_export_guidelines_accepted do |user|
          user.wiki_export_guidelines_accepted_at.present?
        end
        field :deletion_scheduled_at
      end
    end
  end
end
