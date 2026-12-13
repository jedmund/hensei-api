require 'rails_helper'

RSpec.describe 'Collection Characters API', type: :request do
  let(:user) { create(:user) }
  let(:other_user) { create(:user) }
  let(:access_token) do
    Doorkeeper::AccessToken.create!(resource_owner_id: user.id, expires_in: 30.days, scopes: 'public')
  end
  let(:headers) do
    { 'Authorization' => "Bearer #{access_token.token}", 'Content-Type' => 'application/json' }
  end

  let(:character) { create(:character, :transcendable) }
  let(:awakening) { create(:awakening, object_type: 'Character') }

  describe 'GET /api/v1/users/:user_id/collection/characters' do
    let(:first_character) { create(:character) }
    let(:second_character) { create(:character) }

    before do
      create(:collection_character, user: user, character: first_character, uncap_level: 5)
      create(:collection_character, user: user, character: second_character, uncap_level: 3)
      create(:collection_character, user: other_user)
    end

    it 'returns the current user\'s collection characters' do
      get "/api/v1/users/#{user.id}/collection/characters", headers: headers

      expect(response).to have_http_status(:ok)
      json = response.parsed_body
      expect(json['characters'].length).to eq(2)
      expect(json['meta']['count']).to eq(2)
    end

    it 'supports pagination' do
      get "/api/v1/users/#{user.id}/collection/characters", params: { page: 1, limit: 1 }, headers: headers

      expect(response).to have_http_status(:ok)
      json = response.parsed_body
      expect(json['characters'].length).to eq(1)
      expect(json['meta']['total_pages']).to be >= 2
    end

    it 'supports filtering by element' do
      fire_character = create(:character, element: 0)
      create(:collection_character, user: user, character: fire_character)

      get "/api/v1/users/#{user.id}/collection/characters", params: { element: 0 }, headers: headers

      expect(response).to have_http_status(:ok)
      json = response.parsed_body
      characters = json['characters']
      expect(characters.all? { |c| c['character']['element'] == 0 }).to be true
    end

    it 'supports filtering by rarity' do
      ssr_character = create(:character, rarity: 3)
      create(:collection_character, user: user, character: ssr_character)

      get "/api/v1/users/#{user.id}/collection/characters", params: { rarity: 3 }, headers: headers

      expect(response).to have_http_status(:ok)
      json = response.parsed_body
      characters = json['characters']
      expect(characters.all? { |c| c['character']['rarity'] == 3 }).to be true
    end

    it 'supports filtering by both element and rarity' do
      fire_ssr = create(:character, element: 0, rarity: 3)
      water_ssr = create(:character, element: 4, rarity: 3)
      fire_sr = create(:character, element: 0, rarity: 2)

      create(:collection_character, user: user, character: fire_ssr)
      create(:collection_character, user: user, character: water_ssr)
      create(:collection_character, user: user, character: fire_sr)

      get "/api/v1/users/#{user.id}/collection/characters", params: { element: 0, rarity: 3 }, headers: headers

      expect(response).to have_http_status(:ok)
      json = response.parsed_body
      characters = json['characters']
      expect(characters.length).to eq(1)
      expect(characters.first['character']['element']).to eq(0)
      expect(characters.first['character']['rarity']).to eq(3)
    end

    it 'supports filtering by series' do
      grand_series = create(:character_series, :grand)
      grand_char = create(:character)
      create(:character_series_membership, character: grand_char, character_series: grand_series)
      create(:collection_character, user: user, character: grand_char)

      other_char = create(:character)
      create(:collection_character, user: user, character: other_char)

      get "/api/v1/users/#{user.id}/collection/characters",
          params: { series: grand_series.id }, headers: headers

      expect(response).to have_http_status(:ok)
      json = response.parsed_body
      expect(json['characters'].length).to eq(1)
    end

    describe 'filtering by perpetuity ring' do
      let!(:ringed) { create(:collection_character, user: user, character: create(:character), perpetuity: true) }

      def returned_ids(perpetuity)
        get "/api/v1/users/#{user.id}/collection/characters", params: { perpetuity: }, headers: headers
        expect(response).to have_http_status(:ok)
        response.parsed_body['characters'].pluck('id')
      end

      it 'returns only ringed characters for 1' do
        expect(returned_ids('1')).to eq([ringed.id])
      end

      it 'returns only characters without a ring for 0' do
        ids = returned_ids('0')
        expect(ids.length).to eq(2)
        expect(ids).not_to include(ringed.id)
      end

      it 'returns both for 1,0' do
        expect(returned_ids('1,0').length).to eq(3)
      end

      it 'ignores the filter for unowned characters' do
        create(:character)
        get "/api/v1/users/#{user.id}/collection/characters",
            params: { unowned: true, perpetuity: '1' }, headers: headers

        expect(response).to have_http_status(:ok)
        expect(response.parsed_body['characters']).not_to be_empty
      end
    end

    it 'returns empty array when filters match nothing' do
      fire_character = create(:character, element: 0, rarity: 3)
      create(:collection_character, user: user, character: fire_character)

      get "/api/v1/users/#{user.id}/collection/characters", params: { element: 4, rarity: 2 }, headers: headers

      expect(response).to have_http_status(:ok)
      json = response.parsed_body
      expect(json['characters']).to be_empty
    end

    it 'returns forbidden for private collection without authentication' do
      private_user = create(:user, collection_privacy: :private_collection)
      create(:collection_character, user: private_user)

      get "/api/v1/users/#{private_user.id}/collection/characters"
      expect(response).to have_http_status(:forbidden)
    end
  end

  describe 'GET /api/v1/users/:user_id/collection/characters?unowned=true' do
    it 'returns characters not in the user\'s collection' do
      owned_char = create(:character)
      unowned_char1 = create(:character)
      unowned_char2 = create(:character)
      create(:collection_character, user: user, character: owned_char)

      get "/api/v1/users/#{user.id}/collection/characters", params: { unowned: true }, headers: headers

      expect(response).to have_http_status(:ok)
      json = response.parsed_body
      returned_ids = json['characters'].pluck('id')
      expect(returned_ids).to include(unowned_char1.id, unowned_char2.id)
      expect(returned_ids).not_to include(owned_char.id)
    end

    it 'returns unowned characters when requesting another user with public collection' do
      owned_char = create(:character)
      unowned_char = create(:character)
      create(:collection_character, user: other_user, character: owned_char)

      get "/api/v1/users/#{other_user.id}/collection/characters", params: { unowned: true }, headers: headers

      expect(response).to have_http_status(:ok)
      json = response.parsed_body
      returned_ids = json['characters'].pluck('id')
      expect(returned_ids).to include(unowned_char.id)
      expect(returned_ids).not_to include(owned_char.id)
    end

    it 'returns 403 when requesting unowned characters from a private collection' do
      private_user = create(:user, collection_privacy: :private_collection)

      get "/api/v1/users/#{private_user.id}/collection/characters", params: { unowned: true }, headers: headers

      expect(response).to have_http_status(:forbidden)
    end

    it 'filters by element in unowned mode' do
      fire_char = create(:character, element: 0)
      water_char = create(:character, element: 4)
      owned_fire_char = create(:character, element: 0)
      create(:collection_character, user: user, character: owned_fire_char)

      get "/api/v1/users/#{user.id}/collection/characters",
          params: { unowned: true, element: 0 }, headers: headers

      expect(response).to have_http_status(:ok)
      json = response.parsed_body
      returned_ids = json['characters'].pluck('id')
      expect(returned_ids).to include(fire_char.id)
      expect(returned_ids).not_to include(water_char.id)
      expect(returned_ids).not_to include(owned_fire_char.id)
      expect(json['characters'].all? { |c| c['element'] == 0 }).to be true
    end

    it 'searches by name in unowned mode' do
      matching_char = create(:character, name_en: 'Zeta Unique Name')
      other_char = create(:character, name_en: 'Lyria Different Name')

      get "/api/v1/users/#{user.id}/collection/characters",
          params: { unowned: true, search: 'Unique' }, headers: headers

      expect(response).to have_http_status(:ok)
      json = response.parsed_body
      returned_ids = json['characters'].pluck('id')
      expect(returned_ids).to include(matching_char.id)
      expect(returned_ids).not_to include(other_char.id)
    end

    it 'sorts by name while filtering by series in unowned mode' do
      grand_series = create(:character_series, :grand)
      grand_char = create(:character)
      create(:character_series_membership, character: grand_char, character_series: grand_series)

      # Both name sort and the series join reference name_en/name_jp; without
      # qualifying the column this 500s with PG::AmbiguousColumn.
      get "/api/v1/users/#{user.id}/collection/characters",
          params: { unowned: true, series: grand_series.id, sort: 'name_asc' }, headers: headers

      expect(response).to have_http_status(:ok)
      json = response.parsed_body
      returned_ids = json['characters'].pluck('id')
      expect(returned_ids).to include(grand_char.id)
    end

    it 'searches by name while filtering by series in unowned mode' do
      grand_series = create(:character_series, :grand)
      matching_char = create(:character, name_en: 'Zeta Unique Name')
      create(:character_series_membership, character: matching_char, character_series: grand_series)

      get "/api/v1/users/#{user.id}/collection/characters",
          params: { unowned: true, series: grand_series.id, search: 'Unique' }, headers: headers

      expect(response).to have_http_status(:ok)
      json = response.parsed_body
      returned_ids = json['characters'].pluck('id')
      expect(returned_ids).to include(matching_char.id)
    end

    it 'does not return a character the user owns when requesting unowned' do
      owned_char = create(:character)
      create(:collection_character, user: user, character: owned_char)

      get "/api/v1/users/#{user.id}/collection/characters",
          params: { unowned: true, search: owned_char.name_en }, headers: headers

      expect(response).to have_http_status(:ok)
      json = response.parsed_body
      returned_ids = json['characters'].pluck('id')
      expect(returned_ids).not_to include(owned_char.id)
      expect(json['meta']['count']).to eq(0)
    end
  end

  describe 'GET /api/v1/users/:user_id/collection/characters/:id' do
    let!(:collection_character) { create(:collection_character, user: user, character: character) }

    it 'returns the collection character' do
      get "/api/v1/users/#{user.id}/collection/characters/#{collection_character.id}", headers: headers

      expect(response).to have_http_status(:ok)
      json = response.parsed_body
      expect(json['id']).to eq(collection_character.id)
      expect(json['character']['id']).to eq(character.id)
    end

    it 'returns not found for other user\'s character' do
      other_collection = create(:collection_character, user: other_user)
      get "/api/v1/users/#{user.id}/collection/characters/#{other_collection.id}", headers: headers

      expect(response).to have_http_status(:not_found)
    end

    it 'returns not found for non-existent character' do
      get "/api/v1/users/#{user.id}/collection/characters/#{SecureRandom.uuid}", headers: headers

      expect(response).to have_http_status(:not_found)
    end
  end

  describe 'POST /api/v1/collection_characters' do
    let(:valid_attributes) do
      {
        collection_character: {
          character_id: character.id,
          uncap_level: 3,
          transcendence_step: 0,
          perpetuity: false,
          awakening_id: awakening.id,
          awakening_level: 5
        }
      }
    end

    it 'creates a new collection character' do
      expect do
        post '/api/v1/collection/characters', params: valid_attributes.to_json, headers: headers
      end.to change(CollectionCharacter, :count).by(1)

      expect(response).to have_http_status(:created)
      json = response.parsed_body
      expect(json['character']['id']).to eq(character.id)
      expect(json['uncap_level']).to eq(3)
    end

    it 'returns error when character already in collection' do
      create(:collection_character, user: user, character: character)

      expect do
        post '/api/v1/collection/characters', params: valid_attributes.to_json, headers: headers
      end.not_to change(CollectionCharacter, :count)

      expect(response).to have_http_status(:conflict)
      json = response.parsed_body
      expect(json['error']['message']).to include('already exists in your collection')
    end

    it 'returns error with invalid awakening type' do
      weapon_awakening = create(:awakening, object_type: 'Weapon')
      invalid_attributes = valid_attributes.deep_merge(
        collection_character: { awakening_id: weapon_awakening.id }
      )

      expect do
        post '/api/v1/collection/characters', params: invalid_attributes.to_json, headers: headers
      end.not_to change(CollectionCharacter, :count)

      expect(response).to have_http_status(:unprocessable_content)
      json = response.parsed_body
      expect(json['errors'].to_s).to include('must be a character awakening')
    end

    it 'returns error with invalid transcendence' do
      invalid_attributes = valid_attributes.deep_merge(
        collection_character: { uncap_level: 3, transcendence_step: 5 }
      )

      expect do
        post '/api/v1/collection/characters', params: invalid_attributes.to_json, headers: headers
      end.not_to change(CollectionCharacter, :count)

      expect(response).to have_http_status(:unprocessable_content)
      json = response.parsed_body
      expect(json['errors'].to_s).to include('requires uncap level 5')
    end
  end

  describe 'PUT /api/v1/collection_characters/:id' do
    let!(:collection_character) { create(:collection_character, user: user, character: character, uncap_level: 3) }

    let(:update_attributes) do
      {
        collection_character: {
          uncap_level: 5,
          transcendence_step: 3,
          ring1: { modifier: 1, strength: 12.5 }
        }
      }
    end

    it 'updates the collection character' do
      put "/api/v1/collection/characters/#{collection_character.id}",
          params: update_attributes.to_json, headers: headers

      expect(response).to have_http_status(:ok)
      json = response.parsed_body
      expect(json['uncap_level']).to eq(5)
      expect(json['transcendence_step']).to eq(3)
      # ring1 is now serialized at over_mastery[0] in the unified shape.
      expect(json['over_mastery'][0]['modifier']).to eq(1)
    end

    it 'returns not found for other user\'s character' do
      other_collection = create(:collection_character, user: other_user, uncap_level: 3)
      put "/api/v1/collection/characters/#{other_collection.id}",
          params: update_attributes.to_json, headers: headers

      expect(response).to have_http_status(:not_found)
      expect(other_collection.reload.uncap_level).to eq(3)
    end

    it 'returns error with invalid ring data' do
      invalid_attributes = {
        collection_character: {
          ring1: { modifier: 1, strength: nil } # Invalid: missing strength
        }
      }

      put "/api/v1/collection/characters/#{collection_character.id}",
          params: invalid_attributes.to_json, headers: headers

      expect(response).to have_http_status(:unprocessable_content)
      json = response.parsed_body
      expect(json['errors'].to_s).to include('Ring 1 must have both modifier and strength')
    end
  end

  describe 'DELETE /api/v1/collection_characters/:id' do
    let!(:collection_character) { create(:collection_character, user: user, character: character) }

    it 'deletes the collection character' do
      expect do
        delete "/api/v1/collection/characters/#{collection_character.id}", headers: headers
      end.to change(CollectionCharacter, :count).by(-1)

      expect(response).to have_http_status(:no_content)
    end

    it 'returns not found for other user\'s character' do
      other_collection = create(:collection_character, user: other_user)

      expect do
        delete "/api/v1/collection/characters/#{other_collection.id}", headers: headers
      end.not_to change(CollectionCharacter, :count)

      expect(response).to have_http_status(:not_found)
    end
  end

  describe 'DELETE /api/v1/collection/characters/batch_destroy' do
    let!(:collection_character) { create(:collection_character, user: user, character: character) }
    let!(:grid_character) do
      create(:grid_character, party: create(:party, user: user), character: character,
                              collection_character: collection_character)
    end

    it 'deletes characters that are used in a party and orphans their grid characters' do
      delete '/api/v1/collection/characters/batch_destroy',
             params: { ids: [collection_character.id] }.to_json, headers: headers

      expect(response).to have_http_status(:ok)
      expect(response.parsed_body['meta']['deleted']).to eq(1)
      expect(CollectionCharacter.exists?(collection_character.id)).to be false
      expect(grid_character.reload).to have_attributes(orphaned: true, collection_character_id: nil)
    end
  end
end
