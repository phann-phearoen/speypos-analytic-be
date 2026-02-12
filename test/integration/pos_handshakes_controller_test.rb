require "test_helper"

class PosHandshakesControllerTest < ActionDispatch::IntegrationTest
  fixtures :stores, :store_clients

  test "returns store metadata for valid api key" do
    client = store_clients(:main_client)
    assert_nil client.linked_at

    post "/pos/handshake", headers: { "X-Api-Key" => "main-api-key" }, as: :json

    assert_response :success
    body = response.parsed_body
    assert_equal client.store_id, body.dig("data", "store", "id")
    assert_equal client.id, body.dig("data", "store_client", "id")

    client.reload
    assert_not_nil client.linked_at
    assert_not_nil client.last_seen_at
  end

  test "rejects revoked api key" do
    post "/pos/handshake", headers: { "X-Api-Key" => "revoked-api-key" }, as: :json

    assert_response :unauthorized
  end

  test "rejects invalid api key" do
    post "/pos/handshake", headers: { "X-Api-Key" => "nope" }, as: :json

    assert_response :unauthorized
  end
end
