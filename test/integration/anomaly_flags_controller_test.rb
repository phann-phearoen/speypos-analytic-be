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
    ids = response.parsed_body.fetch("data").fetch("anomaly_flags").map { |f| f["id"] }
    assert_includes ids, anomaly_flags(:one).id
    pagination = response.parsed_body.fetch("meta").fetch("pagination")
    assert_equal 1, pagination["page"]
    assert_equal 50, pagination["per_page"]
    assert pagination["count"].positive?
    assert pagination["total"].positive?
    assert pagination["total_pages"] >= 1
  end

  test "list can filter acknowledged" do
    cookie = login_user(email: users(:owner_main).email)
    anomaly_flags(:one).update!(acknowledged: true)

    get "/stores/#{stores(:one).id}/anomaly_flags", params: { acknowledged: true }, headers: { "HTTP_COOKIE" => cookie }

    assert_response :success
	  flags = response.parsed_body.fetch("data").fetch("anomaly_flags")
    assert flags.all? { |f| f["acknowledged"] }
  end

  test "owner can acknowledge a flag" do
    cookie = login_user(email: users(:owner_main).email)
    flag = anomaly_flags(:one)
    flag.update!(acknowledged: false, acknowledged_at: nil)

    patch "/stores/#{flag.store_id}/anomaly_flags/#{flag.id}", headers: { "HTTP_COOKIE" => cookie }, as: :json

    assert_response :success
	  body = response.parsed_body.fetch("data")
    assert_equal true, body["acknowledged"]
    assert body["acknowledged_at"].present?
  end

  test "owner can bulk acknowledge" do
    cookie = login_user(email: users(:owner_main).email)
    flag = anomaly_flags(:one)
    flag.update!(acknowledged: false, acknowledged_at: nil)

    post "/stores/#{flag.store_id}/anomaly_flags/acknowledge", params: { ids: [flag.id] }, headers: { "HTTP_COOKIE" => cookie }, as: :json

    assert_response :success
	  body = response.parsed_body.fetch("data")
    assert_includes body["acknowledged_ids"], flag.id
    flag.reload
    assert flag.acknowledged?
  end

  test "non-owner cannot list anomaly flags" do
    cookie = login_user(email: users(:manager).email)

    get "/stores/#{stores(:two).id}/anomaly_flags", headers: { "HTTP_COOKIE" => cookie }

    assert_response :forbidden
  end
end
