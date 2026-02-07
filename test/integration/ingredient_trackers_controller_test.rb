require "test_helper"

class IngredientTrackersControllerTest < ActionDispatch::IntegrationTest
  fixtures :users, :stores, :store_users, :ingredient_trackers

  def login_user(email:)
    post "/auth/login", params: { email: email, password: "password123" }, as: :json
    assert_response :success
    response.headers["Set-Cookie"].to_s.split(";").first
  end

  test "owner can create ingredient tracker" do
    cookie = login_user(email: users(:owner_main).email)

    assert_difference -> { IngredientTracker.count }, 1 do
      post "/stores/#{stores(:one).id}/ingredient_trackers", params: { ingredient_tracker: { name: "Beans", base_unit: "kg" } }, headers: { "HTTP_COOKIE" => cookie }, as: :json
    end

    assert_response :created
	  assert_equal "Beans", response.parsed_body.dig("data", "name")
  end

  test "manager cannot create ingredient tracker" do
    cookie = login_user(email: users(:manager).email)

    post "/stores/#{stores(:two).id}/ingredient_trackers", params: { ingredient_tracker: { name: "Milk", base_unit: "l" } }, headers: { "HTTP_COOKIE" => cookie }, as: :json

    assert_response :forbidden
  end

  test "index is owner-only and scoped to store" do
    cookie = login_user(email: users(:owner_main).email)

    get "/stores/#{stores(:one).id}/ingredient_trackers", headers: { "HTTP_COOKIE" => cookie }

    assert_response :success
	  ids = response.parsed_body.fetch("data").fetch("ingredient_trackers").map { |t| t["id"] }
    assert_includes ids, ingredient_trackers(:one).id
    refute_includes ids, ingredient_trackers(:two).id
  end
end
