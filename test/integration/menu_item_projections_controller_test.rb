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

  test "owner can view suggestions aggregated from order events" do
    cookie = login_user(email: users(:owner_main).email)

    get "/stores/#{stores(:one).id}/menu_item_projections/suggestions", headers: { "HTTP_COOKIE" => cookie }

    assert_response :success
    suggestions = response.parsed_body.fetch("data").fetch("suggestions")

    cappuccino = suggestions.find { |s| s["external_menu_item_id"] == "CAPPUCCINO" }
    americano = suggestions.find { |s| s["external_menu_item_id"] == "AMERICANO" }
    custom_temp = suggestions.find { |s| s["external_menu_item_id"] == "customization:temp:iced" && s["projection_type"] == "customization" }

    assert_equal 3, cappuccino["occurrence_count"]
    assert_includes cappuccino["source_batch_ids"], event_batches(:one).id
    assert_includes cappuccino["source_batch_ids"], event_batches(:order_batch).id
    assert_equal "Cappuccino", cappuccino["display_name"]
    assert_equal "menu_item", cappuccino["projection_type"]
    assert_equal true, cappuccino["exists"]
    assert_equal 1, americano["occurrence_count"]
    assert_equal false, americano["exists"]
    assert_equal "Temp: Iced", custom_temp["display_name"]
    assert_equal false, custom_temp["exists"]
  end

  test "accept_suggestions dry_run reports without creating" do
    cookie = login_user(email: users(:owner_main).email)

    assert_no_difference -> { MenuItemProjection.count } do
      post "/stores/#{stores(:one).id}/menu_item_projections/accept_suggestions", params: { dry_run: true }, headers: { "HTTP_COOKIE" => cookie }, as: :json
    end

    assert_response :success
    summary = response.parsed_body.fetch("data").fetch("summary")
    assert_equal 5, summary.dig("counts", "created")
    assert_equal 2, summary.dig("counts", "skipped")
  end

  test "accept_suggestions creates missing projections without overwriting" do
    cookie = login_user(email: users(:owner_main).email)

    assert_difference -> { MenuItemProjection.count }, 5 do
      post "/stores/#{stores(:one).id}/menu_item_projections/accept_suggestions", params: { dry_run: false }, headers: { "HTTP_COOKIE" => cookie }, as: :json
    end

    assert_response :success

    cappuccino = menu_item_projections(:cappuccino_existing).reload
    assert_equal "Cappuccino V1", cappuccino.display_name
    assert_equal Time.zone.parse("2026-02-02 18:00:00"), cappuccino.first_seen_at
    assert_equal Time.zone.parse("2026-02-03 09:00:00"), cappuccino.last_seen_at

    americano = MenuItemProjection.find_by(external_menu_item_id: "AMERICANO", store: stores(:one))
    assert_equal "Americano", americano.display_name

    latte = MenuItemProjection.find_by(external_menu_item_id: "LATTE", store: stores(:one))
    assert_equal "Cafe Latte", latte.display_name
  end

  test "accept_suggestions can overwrite display name when flagged" do
    cookie = login_user(email: users(:owner_main).email)

    assert_difference -> { MenuItemProjection.count }, 5 do
      post "/stores/#{stores(:one).id}/menu_item_projections/accept_suggestions", params: { dry_run: false, overwrite_display_name: true }, headers: { "HTTP_COOKIE" => cookie }, as: :json
    end

    assert_response :success

    cappuccino = menu_item_projections(:cappuccino_existing).reload
    assert_equal "Cappuccino", cappuccino.display_name
  end

  test "accept_suggestions supports external_menu_item_ids filter" do
    cookie = login_user(email: users(:owner_main).email)

    assert_no_difference -> { MenuItemProjection.count } do
      post "/stores/#{stores(:one).id}/menu_item_projections/accept_suggestions",
           params: { dry_run: true, external_menu_item_ids: ["AMERICANO"] },
           headers: { "HTTP_COOKIE" => cookie },
           as: :json
    end

    assert_response :success
    summary = response.parsed_body.fetch("data").fetch("summary")

    assert_equal 1, summary.dig("counts", "candidates")
    assert_equal 1, summary.dig("counts", "created")
    assert_equal 0, summary.dig("counts", "skipped")
  end
end
