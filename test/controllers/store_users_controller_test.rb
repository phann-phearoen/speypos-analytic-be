require "test_helper"

class StoreUsersControllerTest < ActionDispatch::IntegrationTest
  setup do
    @store = stores(:two)
    @owner = users(:owner_two)
  end

  test "lists store users for owner" do
    get store_store_users_url(@store), headers: auth_headers(@owner)

    assert_response :success

    body = JSON.parse(response.body)
    memberships = body.dig("data", "store_users")
    emails = memberships.map { |m| m["user_email"] }.compact

    assert_equal 2, memberships.size
    assert_includes emails, users(:owner_two).email
    assert_includes emails, users(:manager).email
    assert_equal %w[owner manager].sort, memberships.map { |m| m["role"] }.sort
  end

  test "forbids manager from listing" do
    get store_store_users_url(@store), headers: auth_headers(users(:manager))

    assert_response :forbidden
  end
end
