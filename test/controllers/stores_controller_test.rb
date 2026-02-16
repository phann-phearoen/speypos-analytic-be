require "test_helper"

class StoresControllerTest < ActionDispatch::IntegrationTest
  setup do
    @store = stores(:one)
    @owner = users(:owner_main)
  end

  test "updates a store as owner" do
    patch store_url(@store), params: { store: { name: "Updated Name", timezone: "America/New_York" } }, headers: auth_headers(@owner)

    assert_response :success

    @store.reload
    body = JSON.parse(response.body)

    assert_equal "Updated Name", @store.name
    assert_equal "America/New_York", @store.timezone
    assert_equal @store.name, body.dig("data", "name")
  end

  test "forbids manager from updating store" do
    patch store_url(@store), params: { store: { name: "Nope" } }, headers: auth_headers(users(:manager))

    assert_response :forbidden
  end
end
