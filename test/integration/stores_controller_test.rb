require "test_helper"

class StoresControllerTest < ActionDispatch::IntegrationTest
  def login_user(email:, password:)
    post "/auth/login", params: { email: email, password: password }, as: :json
    assert_response :success
    response.headers["Set-Cookie"].to_s.split(";").first
  end

  def create_user(email:)
    User.create!(email: email, password: "password123")
  end

  test "create store assigns owner and membership atomically" do
    owner = create_user(email: "store-owner@example.com")
    cookie = login_user(email: owner.email, password: "password123")

    assert_difference -> { Store.count }, 1 do
      assert_difference -> { StoreUser.count }, 1 do
        post "/stores", params: { store: { name: "My Store", timezone: "UTC" } }, headers: { "HTTP_COOKIE" => cookie }, as: :json
      end
    end

    assert_response :created
	  body = response.parsed_body.fetch("data")
	  store = Store.find(body["id"])
    assert_equal owner.id, store.owner_user_id
    assert_equal "owner", store.store_users.find_by(user_id: owner.id)&.role
  end

  test "create store unauthenticated returns 401" do
    post "/stores", params: { store: { name: "Nope", timezone: "UTC" } }, as: :json
    assert_response :unauthorized
  end

  test "create store invalid params returns 422 and no store created" do
    owner = create_user(email: "invalid-store-owner@example.com")
    cookie = login_user(email: owner.email, password: "password123")

    assert_no_difference -> { Store.count } do
      post "/stores", params: { store: { name: "", timezone: "" } }, headers: { "HTTP_COOKIE" => cookie }, as: :json
    end

    assert_response :unprocessable_entity
  end

  test "show as owner returns store" do
    owner = create_user(email: "show-owner@example.com")
    store = Store.create!(name: "Owned Store", timezone: "UTC", owner_user: owner)
    cookie = login_user(email: owner.email, password: "password123")

    get "/stores/#{store.id}", headers: { "HTTP_COOKIE" => cookie }

    assert_response :success
	  assert_equal store.id, response.parsed_body.dig("data", "id")
  end

  test "show as member returns store" do
    owner = create_user(email: "member-owner@example.com")
    member = create_user(email: "member@example.com")
    store = Store.create!(name: "Member Store", timezone: "UTC", owner_user: owner)
    store.store_users.create!(user: member, role: "manager")
    cookie = login_user(email: member.email, password: "password123")

    get "/stores/#{store.id}", headers: { "HTTP_COOKIE" => cookie }

    assert_response :success
  end

  test "show as non-member returns 403" do
    owner = create_user(email: "nm-owner@example.com")
    outsider = create_user(email: "outsider@example.com")
    store = Store.create!(name: "Private Store", timezone: "UTC", owner_user: owner)
    cookie = login_user(email: outsider.email, password: "password123")

    get "/stores/#{store.id}", headers: { "HTTP_COOKIE" => cookie }

    assert_response :forbidden
  end

  test "show unauthenticated returns 401" do
    owner = create_user(email: "unauth-owner@example.com")
    store = Store.create!(name: "Store", timezone: "UTC", owner_user: owner)

    get "/stores/#{store.id}"

    assert_response :unauthorized
  end
end
