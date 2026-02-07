require "test_helper"

class StoreUsersControllerTest < ActionDispatch::IntegrationTest
  def login_user(email:, password:)
    post "/auth/login", params: { email: email, password: password }, as: :json
    assert_response :success
    response.headers["Set-Cookie"].to_s.split(";").first
  end

  def create_user(email:)
    User.create!(email: email, password: "password123")
  end

  test "owner can add manager to store" do
    owner = create_user(email: "owner-add@example.com")
    member = create_user(email: "member-add@example.com")
    store = Store.create!(name: "Add Store", timezone: "UTC", owner_user: owner)
    cookie = login_user(email: owner.email, password: "password123")

    assert_difference -> { StoreUser.count }, 1 do
      post "/stores/#{store.id}/users", params: { store_user: { user_id: member.id, role: "manager" } }, headers: { "HTTP_COOKIE" => cookie }, as: :json
    end

    assert_response :created
	  payload = response.parsed_body.fetch("data")
    assert_equal "manager", payload["role"]
  end

  test "owner cannot add duplicate membership" do
    owner = create_user(email: "owner-dupe@example.com")
    member = create_user(email: "member-dupe@example.com")
    store = Store.create!(name: "Dupe Store", timezone: "UTC", owner_user: owner)
    store.store_users.create!(user: member, role: "manager")
    cookie = login_user(email: owner.email, password: "password123")

    assert_no_difference -> { StoreUser.count } do
      post "/stores/#{store.id}/users", params: { store_user: { user_id: member.id, role: "manager" } }, headers: { "HTTP_COOKIE" => cookie }, as: :json
    end

    assert_response :unprocessable_entity
  end

  test "non-owner member cannot add users" do
    owner = create_user(email: "owner-noadd@example.com")
    member = create_user(email: "member-noadd@example.com")
    other = create_user(email: "other-noadd@example.com")
    store = Store.create!(name: "Restrict Store", timezone: "UTC", owner_user: owner)
    store.store_users.create!(user: member, role: "manager")
    cookie = login_user(email: member.email, password: "password123")

    post "/stores/#{store.id}/users", params: { store_user: { user_id: other.id, role: "manager" } }, headers: { "HTTP_COOKIE" => cookie }, as: :json

    assert_response :forbidden
  end

  test "unauthenticated cannot add users" do
    owner = create_user(email: "owner-unauth-add@example.com")
    member = create_user(email: "member-unauth-add@example.com")
    store = Store.create!(name: "Unauth Store", timezone: "UTC", owner_user: owner)

    post "/stores/#{store.id}/users", params: { store_user: { user_id: member.id, role: "manager" } }, as: :json

    assert_response :unauthorized
  end
end
