Rails.application.routes.draw do
  use_doorkeeper do
    controllers tokens: 'tokens'
    skip_controllers :applications, :authorized_applications, :authorizations
  end

  # The API isn't meant to be crawled. (public/ isn't served in production.)
  get '/robots.txt', to: proc {
    [200, { 'Content-Type' => 'text/plain', 'Cache-Control' => 'public, max-age=86400' }, ["User-agent: *\nDisallow: /\n"]]
  }

  path_prefix = Rails.env.production? ? '/v1' : '/api/v1'

  scope path: path_prefix, module: 'api/v1', defaults: { format: :json } do
    get 'gacha/catalogue', to: 'gacha#catalogue'
    get 'gacha/rate_ups', to: 'historical_banners#rate_ups'
    get 'gacha/pool_on', to: 'historical_banners#pool_on'
    post 'gacha/simulations', to: 'gacha#simulations'
    post 'gacha/until', to: 'gacha#until_result'
    post 'gacha/odds', to: 'gacha#odds'
    get 'gacha/jobs/:token', to: 'gacha#job'
    post 'gacha/banners', to: 'gacha_banners#create'
    get 'gacha/banners/refetch', to: 'gacha_banners#refetch'
    post 'gacha/banners/units', to: 'gacha_banners#unit'
    resources :parties, only: %i[index create update destroy]
    get 'users/me', to: 'users#me'
    get 'users/me/identities', to: 'user_identities#index'
    post 'users/me/identities', to: 'user_identities#create'
    delete 'users/me/identities/:provider', to: 'user_identities#destroy'
    post 'users/me/deletion', to: 'account_deletions#create'
    delete 'users/me/deletion', to: 'account_deletions#destroy'
    post 'auth/:provider', to: 'social_auth#create'
    post 'extension_auth/codes', to: 'extension_auth#create_code'
    post 'extension_auth/token', to: 'extension_auth#token'
    get 'users/search', to: 'users#search'
    resources :users, only: %i[create update show]
    resources :grid_weapons, only: %i[create update destroy]
    resources :grid_characters, only: %i[create update destroy]
    resources :grid_summons, only: %i[create update destroy]
    resources :weapons, only: %i[show create update] do
      collection do
        get 'validate/:granblue_id', action: :validate, as: :validate
        post 'batch_preview'
        get 'element_variants'
      end
      member do
        post 'download_image'
        post 'download_images'
        get 'download_status'
        get 'raw'
        post 'fetch_wiki'
        post 'reparse'
      end
    end
    resources :characters, only: %i[show create update] do
      collection do
        get 'validate/:granblue_id', action: :validate, as: :validate
        post 'batch_preview'
      end
      member do
        post 'download_image'
        post 'download_images'
        get 'download_status'
        get 'raw'
        post 'fetch_wiki'
        post 'reparse'
      end
    end
    resources :character_skill_refreshes, only: %i[create show] do
      member { post 'apply' }
    end
    resources :statuses, only: %i[index show]
    resources :summons, only: %i[show create update] do
      collection do
        get 'validate/:granblue_id', action: :validate, as: :validate
        post 'batch_preview'
      end
      member do
        post 'download_image'
        post 'download_images'
        get 'download_status'
        get 'raw'
        post 'fetch_wiki'
        post 'reparse'
      end
    end
    resources :favorites, only: [:create]
    resources :substitutions, only: %i[create update destroy] do
      collection do
        post 'reorder'
      end
    end
    resources :grid_character_roles, only: %i[index show create update destroy] do
      collection do
        post 'reorder'
      end
      member do
        post 'upload_icon'
      end
    end

    get 'version', to: 'api#version'

    post 'import', to: 'import#create'
    post 'import/weapons', to: 'import#weapons'
    post 'import/summons', to: 'import#summons'
    post 'import/characters', to: 'import#characters'
    post 'import/wiki', to: 'wiki_import#create'

    get 'users/info/:id', to: 'users#info'

    post 'users/edit_keys', to: 'users#deposit_edit_keys'

    post 'parties/migrate', to: 'party_migrations#create'
    post 'parties/preview_migrate', to: 'party_migrations#preview'
    get 'parties/favorites', to: 'parties#favorites'
    get 'parties/:id/skill_boosts', to: 'parties#skill_boosts'
    get 'parties/:id', to: 'parties#show'
    post 'parties/:id/remix', to: 'parties#remix'

    # Party shares
    resources :parties, only: [] do
      resources :shares, controller: 'party_shares', only: [:index, :create, :destroy]
    end

    # Evoking Solomonis: whole-list writes under a party, and the catalogues
    put 'parties/:id/blessings', to: 'party_solomonis#blessings'
    put 'parties/:id/guide_effects', to: 'party_solomonis#guide_effects'
    put 'parties/:id/unseal_priority', to: 'party_solomonis#unseal_priority'
    get 'solomonis/route_evokers', to: 'solomonis#route_evokers'
    get 'solomonis/blessings', to: 'solomonis#blessings'
    get 'solomonis/guide_effects', to: 'solomonis#guide_effects'

    # Wonders: the catalogue, and a team's whole-list write
    get 'wonders', to: 'wonders#index'
    put 'parties/:id/wonders', to: 'party_wonders#update'
    post 'parties/:id/wonders/sync', to: 'party_wonders#sync'

    # Stickers on parties (:id is the party UUID)
    put 'parties/:id/sticker', to: 'party_stickers#update'
    delete 'parties/:id/sticker', to: 'party_stickers#destroy'

    # Team page views, reported by the web app's server (:id is the party UUID)
    post 'parties/:id/view', to: 'party_views#create'

    put 'parties/:id/jobs', to: 'jobs#update_job'
    put 'parties/:id/job_skills', to: 'jobs#update_job_skills'
    delete 'parties/:id/job_skills', to: 'jobs#destroy_job_skill'
    put 'parties/:id/accessory', to: 'jobs#update_accessory'
    delete 'parties/:id/accessory', to: 'jobs#destroy_accessory'

    post 'check/email', to: 'users#check_email'
    post 'check/username', to: 'users#check_username'
    post 'check/gamertag', to: 'crews#check_gamertag'

    post 'password_resets', to: 'password_resets#create'
    put 'password_resets', to: 'password_resets#update'

    post 'email_verifications', to: 'email_verifications#create'
    put 'email_verifications', to: 'email_verifications#update'

    post 'search', to: 'search#all'
    post 'search/characters', to: 'search#characters'
    post 'search/weapons', to: 'search#weapons'
    post 'search/summons', to: 'search#summons'
    post 'search/job_skills', to: 'search#job_skills'
    post 'search/guidebooks', to: 'search#guidebooks'
    get 'search/suggestions', to: 'search#suggestions'

    get 'jobs', to: 'jobs#all'
    post 'jobs', to: 'jobs#create'

    get 'jobs/skills', to: 'job_skills#all'
    post 'job_skills/resolve', to: 'job_skills#resolve'
    # Skills are written by their own id; the job is a param (job_id)
    resources :job_skills, only: %i[show create update destroy] do
      post :download_image, on: :member
    end
    get 'jobs/:id', to: 'jobs#show'
    put 'jobs/:id', to: 'jobs#update'
    get 'jobs/:id/skills', to: 'job_skills#job'
    get 'jobs/:id/emp_skills', to: 'job_skills#emp'
    get 'jobs/:id/accessories', to: 'job_accessories#job'

    # Job Accessories (database management)
    resources :job_accessories, only: %i[index show create update destroy] do
      member do
        post 'download_image'
        post 'download_images'
        get 'download_status'
      end
    end

    get 'characters/:id/related', to: 'characters#related'

    get 'guidebooks', to: 'guidebooks#all'

    # Raids and RaidGroups
    resources :raid_groups, only: %i[index show create update destroy]
    resources :raids, only: %i[index show create update destroy] do
      member do
        post :download_image
        post :download_images
        get :download_status
      end
    end
    get 'raids/groups', to: 'raids#groups' # Legacy endpoint

    patch 'weapon_keys/:id', to: 'weapon_keys#update'
    get 'weapon_keys', to: 'weapon_keys#all'
    get 'weapon_keys/skill_map', to: 'weapon_keys#skill_map'
    resources :bullets, only: %i[index show create update destroy] do
      member do
        post :download_image
        post :download_images
        get :download_status
      end
    end

    resources :weapon_series, only: %i[index show create update destroy] do
      resources :weapon_series_variants, only: %i[create update destroy]
    end
    resources :character_series, only: %i[index show create update destroy]
    resources :summon_series, only: %i[index show create update destroy]

    # Artifacts (read-only reference data)
    resources :artifacts, only: %i[index show] do
      member do
        post :download_image
        post :download_images
        get :download_status
      end
    end
    resources :artifact_skills, only: %i[index show update] do
      collection do
        get 'for_slot/:slot', action: :for_slot, as: :for_slot
      end
    end
    resources :weapon_stat_modifiers, only: %i[index show]
    resources :awakenings, only: %i[index show create update destroy] do
      member do
        post :upload_image
      end
    end
    resources :weapon_skill_data, only: %i[index show create update destroy]
    resources :weapon_skill_effects, only: %i[index create update destroy]
    resources :weapon_skill_versions, only: %i[update]
    resources :skills, only: %i[update]
    post 'calculator/validate_panels', to: 'calculator#validate_panels'
    get 'weapon_skill_families', to: 'weapon_skill_families#index'
    get 'weapon_skill_families/*modifier', to: 'weapon_skill_families#show', format: false
    resources :weapon_skill_boost_types, only: %i[index show]

    # The sticker catalogue (editors manage it)
    resources :stickers, only: %i[index show create update destroy] do
      collection do
        put :reorder
        get :library
      end
      member do
        post :upload_image
        delete :image, action: :remove_image
      end
    end

    # Events (the schedule) and staff picks; editors manage both
    resources :events, only: %i[index show create update] do
      collection do
        post :sync
      end
      member do
        post :approve
        post :hide
        post :upload_image
      end
    end
    resources :featured_parties, only: %i[index create update destroy]
    get 'home', to: 'home#show'

    # Party difficulty
    resources :difficulties, only: %i[index show create update destroy]
    resources :difficulty_components, only: %i[index show update]
    resources :difficulty_rules, only: %i[index show create update destroy] do
      collection do
        get :types
      end
    end
    resources :difficulty_previews, only: %i[create]

    # Editor draft staging — `DELETE /difficulty_drafts` (collection) discards
    # everything for the current user; the resourceful `destroy` handles
    # single-draft drops.
    resources :difficulty_drafts, only: %i[index create destroy] do
      collection do
        get :diff
        post :commit
        delete '', action: :discard_all
      end
      member do
        post :upload_image
      end
    end

    # Grid artifacts
    resources :grid_artifacts, only: %i[create update destroy] do
      member do
        post :sync
      end
    end

    # Sync endpoints for grid items
    post 'grid_characters/:id/sync', to: 'grid_characters#sync'
    post 'grid_characters/:id/switch_style', to: 'grid_characters#switch_style'
    post 'grid_weapons/:id/sync', to: 'grid_weapons#sync'
    post 'grid_weapons/:id/duplicate', to: 'grid_weapons#duplicate'
    post 'grid_summons/:id/sync', to: 'grid_summons#sync'
    post 'grid_summons/:id/duplicate', to: 'grid_summons#duplicate'

    # Sync to collection endpoints (grid item → collection)
    post 'grid_characters/:id/sync_to_collection', to: 'grid_characters#sync_to_collection'
    post 'grid_weapons/:id/sync_to_collection', to: 'grid_weapons#sync_to_collection'
    post 'grid_summons/:id/sync_to_collection', to: 'grid_summons#sync_to_collection'

    post 'parties/:id/sync_all', to: 'parties#sync_all'
    post 'parties/:id/unlink_collection', to: 'parties#unlink_collection'

    # Grid endpoints - new prefixed versions
    post 'grid_characters/resolve', to: 'grid_characters#resolve'
    post 'grid_characters/update_uncap', to: 'grid_characters#update_uncap_level'
    delete 'grid_characters', to: 'grid_characters#destroy'

    post 'grid_weapons/resolve', to: 'grid_weapons#resolve'
    post 'grid_weapons/update_uncap', to: 'grid_weapons#update_uncap_level'
    delete 'grid_weapons', to: 'grid_weapons#destroy'

    post 'grid_summons/update_uncap', to: 'grid_summons#update_uncap_level'
    post 'grid_summons/update_quick_summon', to: 'grid_summons#update_quick_summon'
    delete 'grid_summons', to: 'grid_summons#destroy'

    # Drag-drop API endpoints
    put 'parties/:party_id/grid_weapons/:id/position', to: 'grid_weapons#update_position'
    post 'parties/:party_id/grid_weapons/swap', to: 'grid_weapons#swap'

    put 'parties/:party_id/grid_characters/:id/position', to: 'grid_characters#update_position'
    post 'parties/:party_id/grid_characters/swap', to: 'grid_characters#swap'

    put 'parties/:party_id/grid_summons/:id/position', to: 'grid_summons#update_position'
    post 'parties/:party_id/grid_summons/swap', to: 'grid_summons#swap'


    delete 'favorites', to: 'favorites#destroy'

    # Crews - current user's crew (no ID needed)
    resource :crew, only: %i[show update], controller: 'crews' do
      member do
        get :members
        get :roster
        get :shared_parties
        post :leave
      end
      resources :crew_rosters, only: %i[index show update destroy]
    end

    # Crews - create and manage by ID
    resources :crews, only: %i[create] do
      member do
        post :transfer_captain
      end

      resources :memberships, controller: 'crew_memberships', only: %i[update destroy] do
        collection do
          get 'by_user/:user_id', action: :history, as: :history
        end
        member do
          post :promote
          post :demote
        end
      end

      resources :invitations, controller: 'crew_invitations', only: %i[index create]

      resources :phantom_players, only: %i[index show create update destroy] do
        collection do
          post :bulk_create
        end
        member do
          post :assign
          post :confirm_claim
          post :decline_claim
        end
      end
    end

    # Invitations for current user
    resources :invitations, controller: 'crew_invitations', only: [] do
      collection do
        get :pending
      end
      member do
        post :accept
        post :reject
      end
    end

    # Editor-only catalogue collections (filter/sort/facet), see AdminCollection.
    # Events are readable by curators too.
    namespace :admin do
      resources :bullets, only: :index do
        get :schema, on: :collection
      end
      resources :characters, only: :index do
        get :schema, on: :collection
      end
      resources :character_roles, only: :index do
        get :schema, on: :collection
      end
      resources :events, only: :index do
        get :schema, on: :collection
      end
      resources :job_accessories, only: :index do
        get :schema, on: :collection
      end
      resources :job_skills, only: :index do
        get :schema, on: :collection
      end
      resources :jobs, only: :index do
        get :schema, on: :collection
      end
      resources :raid_groups, only: :index do
        get :schema, on: :collection
      end
      resources :raids, only: :index do
        get :schema, on: :collection
      end
      resources :summons, only: :index do
        get :schema, on: :collection
      end
      resources :weapons, only: :index do
        get :schema, on: :collection
      end
      resources :weapon_series, only: :index do
        get :schema, on: :collection
      end
      resources :character_series, only: :index do
        get :schema, on: :collection
      end
      resources :summon_series, only: :index do
        get :schema, on: :collection
      end
      resources :awakenings, only: :index do
        get :schema, on: :collection
      end
      resources :artifact_skills, only: :index do
        get :schema, on: :collection
      end
      resources :stickers, only: :index do
        get :schema, on: :collection
      end
      resources :users, only: %i[index show] do
        get :crews, on: :collection
        patch :role, on: :member, action: :update_role
      end
      # Curators refresh Home and the gacha rate-ups (GBF-279)
      resource :refreshes, only: :show do
        post :home
        post :gacha
      end
    end

    # The current user's notifications (GBF-82)
    resources :notifications, only: :index do
      collection do
        get :unread_count
        post :seen
        post :read_all
      end
      post :read, on: :member
    end

    # Pending phantom claims for current user (outside crew context)
    get :pending_phantom_claims, to: 'phantom_claims#index'

    # GW Events (public read, admin write)
    resources :gw_events, only: %i[index show create update] do
      collection do
        get :status
      end
      member do
        post :participations, to: 'crew_gw_participations#create'
      end
    end

    # Current user's crew GW participations
    scope :crew do
      resources :gw_participations, controller: 'crew_gw_participations', only: %i[index show update] do
        resources :crew_scores, controller: 'gw_crew_scores', only: %i[create update destroy]
        resources :individual_scores, controller: 'gw_individual_scores', only: %i[create update destroy] do
          collection do
            post :batch
          end
        end
      end
      get 'gw_participations/by_event/:event_id', to: 'crew_gw_participations#by_event', as: :gw_participation_by_event

      # Create individual scores by event (auto-creates participation if needed)
      post 'gw_events/:gw_event_id/individual_scores', to: 'gw_individual_scores#create_by_event'
      post 'gw_events/:gw_event_id/individual_scores/batch', to: 'gw_individual_scores#batch_by_event'

      # Unified GW score import from game data
      post 'import_gw_scores', to: 'gw_score_imports#create'
      post 'preview_gw_phantoms', to: 'gw_score_imports#preview'

      # Member/phantom GW score history
      get 'memberships/:id/gw_scores', to: 'crew_memberships#gw_scores'
      get 'phantom_players/:id/gw_scores', to: 'phantom_players#gw_scores'
    end

    # Reading user parties and playlists - scoped to a user
    scope 'users/:user_id', user_id: /[^\/]+/ do
      resources :parties, only: [:index], controller: '/api/v1/user_parties'
      resources :playlists, only: [:index, :show], controller: '/api/v1/playlists'
    end

    # Writing playlists - requires auth
    resources :playlists, only: [:create, :update, :destroy] do
      resources :parties, controller: 'playlist_parties', only: [:create, :destroy]
    end

    # The current user's saved sparks (private to their owner)
    # Draws and spark points the extension reads from the game
    post 'sparks/draws', to: 'spark_captures#draw'
    post 'sparks/points', to: 'spark_captures#points'
    resources :sparks, controller: 'saved_sparks', only: %i[index show create update destroy]

    # Reading collections - works for any user with privacy check
    scope 'users/:user_id', user_id: /[^\/]+/ do
      namespace :collection do
        get :counts, controller: '/api/v1/collection'
        get :game_ids, controller: '/api/v1/collection'
        resources :characters, only: [:index, :show], controller: '/api/v1/collection_characters'
        resources :weapons, only: [:index, :show], controller: '/api/v1/collection_weapons'
        resources :summons, only: [:index, :show], controller: '/api/v1/collection_summons'
        resources :artifacts, only: [:index, :show], controller: '/api/v1/collection_artifacts'
        resources :wonders, only: [:index], controller: '/api/v1/collection_wonders'
      end

      resources :support_summons, only: [:index], controller: '/api/v1/support_summons'
    end

    # Writing to collections - requires auth, operates on current_user
    namespace :collection do
      resources :characters, only: [:create, :update, :destroy], controller: '/api/v1/collection_characters' do
        collection do
          post :batch
          delete :batch_destroy
          post :import
          post :check_updates
        end
      end
      resources :weapons, only: [:create, :update, :destroy], controller: '/api/v1/collection_weapons' do
        collection do
          post :batch
          delete :batch_destroy
          post :import
          post :preview_sync
          post :check_conflicts
          post :check_updates
        end
      end
      resources :summons, only: [:create, :update, :destroy], controller: '/api/v1/collection_summons' do
        collection do
          post :batch
          delete :batch_destroy
          post :import
          post :preview_sync
          post :check_conflicts
          post :check_updates
        end
      end
      resources :job_accessories, controller: '/api/v1/collection_job_accessories',
                only: [:index, :show, :create, :destroy]
      resources :artifacts, only: [:create, :update, :destroy], controller: '/api/v1/collection_artifacts' do
        collection do
          post :batch
          delete :batch_destroy
          post :import
          post :preview_sync
        end
      end
      resources :wonders, only: [:create, :update, :destroy], controller: '/api/v1/collection_wonders' do
        collection do
          post :import
        end
      end
    end

    # Writing support summons - requires auth, operates on current_user
    resources :support_summons, only: [:create, :update, :destroy] do
      collection do
        post :import
      end
    end
  end

end
