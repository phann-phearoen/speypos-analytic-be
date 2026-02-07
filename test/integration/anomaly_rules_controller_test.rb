require "test_helper"

class AnomalyRulesControllerTest < ActionDispatch::IntegrationTest
  fixtures :users, :stores, :store_users, :anomaly_rules

  def login_user(email:)
    post "/auth/login", params: { email: email, password: "password123" }, as: :json
    assert_response :success
    response.headers["Set-Cookie"].to_s.split(";").first
  end

  test "owner can create anomaly rule" do
    cookie = login_user(email: users(:owner_main).email)

    assert_difference -> { AnomalyRule.count }, 1 do
      post "/stores/#{stores(:one).id}/anomaly_rules", params: { anomaly_rule: { name: "Yield High", rule_type: "yield_deviation", threshold_percent: 10, enabled: true } }, headers: { "HTTP_COOKIE" => cookie }, as: :json
    end

    assert_response :created
	  assert_equal "yield_deviation", response.parsed_body.dig("data", "rule_type")
  end

  test "non-owner cannot create anomaly rule" do
    cookie = login_user(email: users(:manager).email)

    post "/stores/#{stores(:two).id}/anomaly_rules", params: { anomaly_rule: { name: "No", rule_type: "yield_deviation", threshold_percent: 5, enabled: true } }, headers: { "HTTP_COOKIE" => cookie }, as: :json

    assert_response :forbidden
  end

  test "update anomaly rule" do
    cookie = login_user(email: users(:owner_main).email)
    rule = anomaly_rules(:one)

    patch "/stores/#{rule.store_id}/anomaly_rules/#{rule.id}", params: { anomaly_rule: { threshold_numeric: 99 } }, headers: { "HTTP_COOKIE" => cookie }, as: :json

    assert_response :success
    rule.reload
    assert_equal 99, rule.threshold_numeric.to_i
  end

  test "destroy anomaly rule" do
    cookie = login_user(email: users(:owner_main).email)
    rule = anomaly_rules(:one)

    assert_difference -> { AnomalyRule.count }, -1 do
      delete "/stores/#{rule.store_id}/anomaly_rules/#{rule.id}", headers: { "HTTP_COOKIE" => cookie }
    end

    assert_response :no_content
  end

  test "index is owner-only and scoped" do
    cookie = login_user(email: users(:owner_main).email)

    get "/stores/#{stores(:one).id}/anomaly_rules", headers: { "HTTP_COOKIE" => cookie }

    assert_response :success
	  ids = response.parsed_body.fetch("data").fetch("anomaly_rules").map { |r| r["id"] }
    assert_includes ids, anomaly_rules(:one).id
    refute_includes ids, anomaly_rules(:two).id
  end
end
