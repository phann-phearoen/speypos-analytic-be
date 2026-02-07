require "test_helper"

class StoreClientsControllerTest < ActionDispatch::IntegrationTest
  fixtures :users, :stores, :store_users, :store_clients

  def login_user(email:, password: "password123")
    post "/auth/login", params: { email: email, password: password }, as: :json
    assert_response :success
    response.headers["Set-Cookie"].to_s.split(";").first
  end

  test "owner can create store client and receive api key" do
    cookie = login_user(email: users(:owner_main).email)

    assert_difference -> { StoreClient.count }, 1 do
      post "/stores/#{stores(:one).id}/clients", params: { store_client: { name: "POS Gamma" } }, headers: { "HTTP_COOKIE" => cookie }, as: :json
    end

    assert_response :created
	  payload = response.parsed_body.fetch("data")
    assert payload["api_key"].present?, "API key should be returned once"

    client = StoreClient.find(payload["id"])
    assert client.authenticate_api_key(payload["api_key"])
  end

  test "manager cannot create store client" do
    cookie = login_user(email: users(:manager).email)

    post "/stores/#{stores(:two).id}/clients", params: { store_client: { name: "POS No" } }, headers: { "HTTP_COOKIE" => cookie }, as: :json

    assert_response :forbidden
  end

  test "rotate regenerates api key and revokes old" do
    cookie = login_user(email: users(:owner_two).email)
    client = store_clients(:second_client)
    old_key = "second-api-key"

    post "/stores/#{client.store_id}/clients/#{client.id}/rotate", headers: { "HTTP_COOKIE" => cookie }, as: :json

    assert_response :success
	  new_key = response.parsed_body.dig("data", "api_key")
    assert new_key.present?
    client.reload

    refute client.authenticate_api_key(old_key), "Old key must be invalid after rotation"

    post "/stores/#{client.store_id}/event_batches", params: { event_batch: { business_date: Date.today, source: "manual" } }, headers: { "X-Api-Key" => old_key }, as: :json
    assert_response :unauthorized

    assert_difference -> { EventBatch.count }, 1 do
      post "/stores/#{client.store_id}/event_batches", params: { event_batch: { business_date: Date.today, source: "manual" } }, headers: { "X-Api-Key" => new_key }, as: :json
    end
    assert_response :created
  end
end
