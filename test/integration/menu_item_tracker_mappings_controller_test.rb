require "test_helper"

class MenuItemTrackerMappingsControllerTest < ActionDispatch::IntegrationTest
  fixtures :users, :stores, :store_users, :ingredient_trackers, :menu_item_projections, :menu_item_tracker_mappings

  def login_user(email:)
    post "/auth/login", params: { email: email, password: "password123" }, as: :json
    assert_response :success
    response.headers["Set-Cookie"].to_s.split(";").first
  end

  test "owner can create mapping within store" do
    cookie = login_user(email: users(:owner_main).email)

    projection = MenuItemProjection.create!(store: stores(:one), external_menu_item_id: "LATTE-NEW", display_name: "Latte New")
    tracker = IngredientTracker.create!(store: stores(:one), name: "Milk", base_unit: "l")

    assert_difference -> { MenuItemTrackerMapping.count }, 1 do
      post "/stores/#{stores(:one).id}/menu_item_mappings", params: { menu_item_tracker_mapping: { menu_item_projection_id: projection.id, ingredient_tracker_id: tracker.id, quantity: 1.5 } }, headers: { "HTTP_COOKIE" => cookie }, as: :json
    end

    assert_response :created
	  assert_equal 1.5, response.parsed_body.dig("data", "quantity").to_f
  end

  test "non-owner cannot create mapping" do
    cookie = login_user(email: users(:manager).email)

    post "/stores/#{stores(:two).id}/menu_item_mappings", params: { menu_item_tracker_mapping: { menu_item_projection_id: menu_item_projections(:two).id, ingredient_tracker_id: ingredient_trackers(:two).id, quantity: 0.5 } }, headers: { "HTTP_COOKIE" => cookie }, as: :json

    assert_response :forbidden
  end

  test "cross-store mapping is rejected" do
    cookie = login_user(email: users(:owner_main).email)

    post "/stores/#{stores(:one).id}/menu_item_mappings", params: { menu_item_tracker_mapping: { menu_item_projection_id: menu_item_projections(:one).id, ingredient_tracker_id: ingredient_trackers(:two).id, quantity: 1 } }, headers: { "HTTP_COOKIE" => cookie }, as: :json

    assert_response :not_found
  end
end
