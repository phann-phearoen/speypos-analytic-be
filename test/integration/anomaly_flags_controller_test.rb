require "test_helper"

class AnomalyFlagsControllerTest < ActionDispatch::IntegrationTest
  fixtures :users, :stores, :store_users, :anomaly_flags

  def login_user(email:)
    post "/auth/login", params: { email: email, password: "password123" }, as: :json
    assert_response :success
    response.headers["Set-Cookie"].to_s.split(";").first
  end

  test "owner can list anomaly flags" do
    cookie = login_user(email: users(:owner_main).email)

    get "/stores/#{stores(:one).id}/anomaly_flags", headers: { "HTTP_COOKIE" => cookie }

    assert_response :success
    ids = response.parsed_body.fetch("anomaly_flags").map { |f| f["id"] }
    assert_includes ids, anomaly_flags(:one).id
  end

  test "non-owner cannot list anomaly flags" do
    cookie = login_user(email: users(:manager).email)

    get "/stores/#{stores(:two).id}/anomaly_flags", headers: { "HTTP_COOKIE" => cookie }

    assert_response :forbidden
  end
end
