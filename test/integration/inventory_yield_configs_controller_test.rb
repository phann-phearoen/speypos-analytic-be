require "test_helper"

class InventoryYieldConfigsControllerTest < ActionDispatch::IntegrationTest
  fixtures :users, :stores, :store_users, :ingredient_trackers, :inventory_yield_configs

  def login_user(email:)
    post "/auth/login", params: { email: email, password: "password123" }, as: :json
    assert_response :success
    response.headers["Set-Cookie"].to_s.split(";").first
  end

  test "owner can create yield config" do
    cookie = login_user(email: users(:owner_main).email)
    tracker = ingredient_trackers(:one)

    tracker.inventory_yield_config&.destroy!

    assert_difference -> { InventoryYieldConfig.count }, 1 do
      post "/stores/#{tracker.store_id}/inventory_yield_configs", params: { inventory_yield_config: { ingredient_tracker_id: tracker.id, expected_output_per_unit: 42 } }, headers: { "HTTP_COOKIE" => cookie }, as: :json
    end

    assert_response :created
	  assert_equal 42, response.parsed_body.dig("data", "expected_output_per_unit").to_i
  end

  test "manager cannot create yield config" do
    cookie = login_user(email: users(:manager).email)
    tracker = ingredient_trackers(:two)

    post "/stores/#{tracker.store_id}/inventory_yield_configs", params: { inventory_yield_config: { ingredient_tracker_id: tracker.id, expected_output_per_unit: 10 } }, headers: { "HTTP_COOKIE" => cookie }, as: :json

    assert_response :forbidden
  end

  test "update yield config" do
    cookie = login_user(email: users(:owner_main).email)
    tracker = ingredient_trackers(:one)
    config = tracker.inventory_yield_config || tracker.create_inventory_yield_config!(expected_output_per_unit: 1)

    patch "/stores/#{tracker.store_id}/inventory_yield_configs/#{tracker.id}", params: { inventory_yield_config: { ingredient_tracker_id: tracker.id, expected_output_per_unit: 55 } }, headers: { "HTTP_COOKIE" => cookie }, as: :json

    assert_response :success
    config.reload
    assert_equal 55, config.expected_output_per_unit.to_i
  end

  test "show returns not_found when missing" do
    cookie = login_user(email: users(:owner_main).email)
    tracker = ingredient_trackers(:one)
    tracker.inventory_yield_config&.destroy!

    get "/stores/#{tracker.store_id}/inventory_yield_configs/#{tracker.id}", headers: { "HTTP_COOKIE" => cookie }

    assert_response :not_found
  end
end
