require "test_helper"

class StoreClientsControllerTest < ActionDispatch::IntegrationTest
  setup do
    @store = stores(:one)
    @owner = users(:owner_main)
    @client = store_clients(:main_client)
  end

  test "revokes a store client" do
    delete store_store_client_url(@store, @client), headers: auth_headers(@owner)

    assert_response :success

    @client.reload
    body = JSON.parse(response.body)

    assert_not_nil @client.revoked_at
    assert_equal @client.revoked_at.as_json, body.dig("data", "revoked_at")
  end

  test "forbids non-owners" do
    delete store_store_client_url(@store, @client), headers: auth_headers(users(:manager))

    assert_response :forbidden
  end
end
