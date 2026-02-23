require "test_helper"

class ApiV1WeeklySalesReportsControllerTest < ActionDispatch::IntegrationTest
  fixtures :users, :stores, :store_users, :events, :event_batches, :menu_item_projections, :store_settings

  def login_user(email:)
    post "/auth/login", params: { email: email, password: "password123" }, as: :json
    assert_response :success
    response.headers["Set-Cookie"].to_s.split(";").first
  end

  test "member can list and show weekly reports" do
    report = Reports::WeeklySalesReportGenerator.new(store: stores(:one), week_start_date: Date.new(2026, 2, 2)).call
    cookie = login_user(email: users(:owner_main).email)

    get "/api/v1/stores/#{stores(:one).id}/reports/weekly_sales_reports", headers: { "HTTP_COOKIE" => cookie }
    assert_response :success
    assert response.parsed_body.dig("data", "weekly_sales_reports").any? { |row| row["id"] == report.id }

    get "/api/v1/stores/#{stores(:one).id}/reports/weekly_sales_reports/#{report.id}", headers: { "HTTP_COOKIE" => cookie }
    assert_response :success
    assert response.parsed_body.dig("data", "top_items").is_a?(Array)
  end

  test "owner can manually trigger weekly report" do
    cookie = login_user(email: users(:owner_main).email)

    assert_difference -> { WeeklySalesReport.where(store: stores(:one)).count }, 1 do
      post "/api/v1/stores/#{stores(:one).id}/reports/weekly_sales_reports/trigger", headers: { "HTTP_COOKIE" => cookie }
    end

    assert_response :success
    assert_equal stores(:one).id, response.parsed_body.dig("data", "store_id")
  end

  test "manager cannot manually trigger weekly report" do
    cookie = login_user(email: users(:manager).email)

    post "/api/v1/stores/#{stores(:two).id}/reports/weekly_sales_reports/trigger", headers: { "HTTP_COOKIE" => cookie }

    assert_response :forbidden
  end

  test "manual trigger validates week_start_date format" do
    cookie = login_user(email: users(:owner_main).email)

    post "/api/v1/stores/#{stores(:one).id}/reports/weekly_sales_reports/trigger", params: { week_start_date: "2026-02-03" }, headers: { "HTTP_COOKIE" => cookie }

    assert_response :unprocessable_entity
    assert_equal "invalid_week_start_date", response.parsed_body.dig("errors", 0, "code")
  end
end
