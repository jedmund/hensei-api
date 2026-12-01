# frozen_string_literal: true

require 'rails_helper'

RSpec.describe 'Api::V1::Users spark capture', type: :request do
  let(:user) { create(:user) }
  let(:headers) { bearer_headers(user).merge('Content-Type' => 'application/json') }

  it 'is off until the player turns it on' do
    expect(user.spark_capture).to be(false)
  end

  it 'turns on and off from the account settings' do
    put "/api/v1/users/#{user.id}", params: { user: { spark_capture: true } }.to_json, headers: headers
    expect(response).to have_http_status(:ok)
    expect(user.reload.spark_capture).to be(true)

    put "/api/v1/users/#{user.id}", params: { user: { spark_capture: false } }.to_json, headers: headers
    expect(user.reload.spark_capture).to be(false)
  end

  it "can't be changed on someone else's account" do
    other = create(:user)
    put "/api/v1/users/#{other.id}", params: { user: { spark_capture: true } }.to_json, headers: headers

    expect(other.reload.spark_capture).to be(false)
  end
end
