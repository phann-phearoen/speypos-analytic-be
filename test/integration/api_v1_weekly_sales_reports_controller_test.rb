require "test_helper"

class ApiV1WeeklySalesReportsControllerTest < ActionDispatch::IntegrationTest
  fixtures :users, :stores, :store_users, :events, :event_batches, :menu_item_projections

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
end
