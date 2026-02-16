require "test_helper"

class InventoryYieldConfigsControllerTest < ActionDispatch::IntegrationTest
  setup do
    @store = stores(:one)
    @owner = users(:owner_main)
  end

  test "lists inventory yield configs for a store" do
    get store_inventory_yield_configs_url(@store), headers: auth_headers(@owner)

    assert_response :success

    body = JSON.parse(response.body)
    configs = body.dig("data", "inventory_yield_configs")
    pagination = body.dig("meta", "pagination")

    assert_equal 1, configs.size
    assert_equal inventory_yield_configs(:one).id, configs.first["id"]
    assert_equal @store.ingredient_trackers.first.id, configs.first["ingredient_tracker_id"]
    assert_not_nil pagination
  end

  test "forbids non-owners" do
    get store_inventory_yield_configs_url(@store), headers: auth_headers(users(:manager))

    assert_response :forbidden
  end
end
