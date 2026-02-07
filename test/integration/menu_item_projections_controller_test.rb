require "test_helper"

class MenuItemProjectionsControllerTest < ActionDispatch::IntegrationTest
  fixtures :users, :stores, :store_users, :menu_item_projections

  def login_user(email:)
    post "/auth/login", params: { email: email, password: "password123" }, as: :json
    assert_response :success
    response.headers["Set-Cookie"].to_s.split(";").first
  end

  test "owner can create menu item projection" do
    cookie = login_user(email: users(:owner_main).email)

    assert_difference -> { MenuItemProjection.count }, 1 do
      post "/stores/#{stores(:one).id}/menu_item_projections", params: { menu_item_projection: { external_menu_item_id: "LATTE", display_name: "Latte" } }, headers: { "HTTP_COOKIE" => cookie }, as: :json
    end

    assert_response :created
	  assert_equal "LATTE", response.parsed_body.dig("data", "external_menu_item_id")
  end

  test "non-owner cannot create menu item projection" do
    cookie = login_user(email: users(:manager).email)

    post "/stores/#{stores(:two).id}/menu_item_projections", params: { menu_item_projection: { external_menu_item_id: "ESP", display_name: "Espresso" } }, headers: { "HTTP_COOKIE" => cookie }, as: :json

    assert_response :forbidden
  end

  test "index is owner-only and scoped" do
    cookie = login_user(email: users(:owner_main).email)

    get "/stores/#{stores(:one).id}/menu_item_projections", headers: { "HTTP_COOKIE" => cookie }

    assert_response :success
	  ids = response.parsed_body.fetch("data").fetch("menu_item_projections").map { |p| p["id"] }
    assert_includes ids, menu_item_projections(:one).id
    refute_includes ids, menu_item_projections(:two).id
  end
end
