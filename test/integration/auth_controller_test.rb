require "test_helper"
require "securerandom"

class AuthControllerTest < ActionDispatch::IntegrationTest
  def login_user(email:, password:)
    post "/auth/login", params: { email: email, password: password }, as: :json
    assert_response :success
    response.headers["Set-Cookie"].to_s.split(";").first
  end

  test "register creates user and sets auth cookie without token in body" do
    email = "new-user-#{SecureRandom.hex(4)}@example.com"

    post "/auth/register", params: { user: { email: email, password: "password123", password_confirmation: "password123" } }, as: :json

    assert_response :created
    body = response.parsed_body
	  assert_equal email, body.dig("data", "user", "email")
    assert_nil body["token"], "token should not be returned in JSON body"

    set_cookie = response.headers["Set-Cookie"].to_s
      assert_includes set_cookie, "auth_token", "auth cookie must be set"
      assert_includes set_cookie.downcase, "httponly"
    assert_includes set_cookie.downcase, "samesite=lax"
  end

  test "register with invalid params returns 422 and no cookie" do
    post "/auth/register", params: { user: { email: "", password: "" } }, as: :json

    assert_response :unprocessable_entity
    assert_nil response.headers["Set-Cookie"], "should not set auth cookie on failure"
  end

  test "login issues cookie and returns user payload only" do
    user = User.create!(email: "login-user@example.com", password: "password123")

    post "/auth/login", params: { email: user.email, password: "password123" }, as: :json

    assert_response :success
    body = response.parsed_body
	  assert_equal user.email, body.dig("data", "user", "email")
    assert_nil body["token"], "token should not be returned in JSON body"

    set_cookie = response.headers["Set-Cookie"].to_s
    assert_includes set_cookie, "auth_token"
    assert_includes set_cookie.downcase, "httponly"
  end

  test "login with bad credentials returns 401" do
    User.create!(email: "bad-creds@example.com", password: "password123")

    post "/auth/login", params: { email: "bad-creds@example.com", password: "wrong" }, as: :json

    assert_response :unauthorized
    assert_nil response.headers["Set-Cookie"], "should not set cookie on failed login"
  end

  test "me requires auth" do
    get "/auth/me"
    assert_response :unauthorized
  end

  test "me returns current user when cookie present" do
    user = User.create!(email: "me-user@example.com", password: "password123")
    cookie = login_user(email: user.email, password: "password123")

    get "/auth/me", headers: { "HTTP_COOKIE" => cookie }

    assert_response :success
	  assert_equal user.email, response.parsed_body.dig("data", "user", "email")
  end

  test "logout clears auth cookie" do
    user = User.create!(email: "logout-user@example.com", password: "password123")
    cookie = login_user(email: user.email, password: "password123")

    delete "/auth/logout", headers: { "HTTP_COOKIE" => cookie }

    assert_response :no_content
    cleared_cookie = response.headers["Set-Cookie"].to_s
    assert_includes cleared_cookie, "auth_token="
    assert_includes cleared_cookie.downcase, "max-age=0"
  end
end
