require "test_helper"

class ApiV1DashboardSalesControllerTest < ActionDispatch::IntegrationTest
  fixtures :users, :stores, :store_users, :events, :event_batches, :menu_item_projections

  def login_user(email:)
    post "/auth/login", params: { email: email, password: "password123" }, as: :json
    assert_response :success
    response.headers["Set-Cookie"].to_s.split(";").first
  end

  test "returns dashboard analytics for date range" do
    cookie = login_user(email: users(:owner_main).email)
    store = stores(:one)

    Reports::DailySalesSummaryUpserter.new(store: store, occurred_at: Time.utc(2026, 2, 2, 12, 0, 0)).call
    Reports::DailySalesSummaryUpserter.new(store: store, occurred_at: Time.utc(2026, 2, 3, 12, 0, 0)).call

    get "/api/v1/stores/#{store.id}/dashboard/sales", params: { start_date: "2026-02-02", end_date: "2026-02-03" }, headers: { "HTTP_COOKIE" => cookie }

    assert_response :success
    assert_equal 4, response.parsed_body.dig("data", "total_orders_count")
    assert_equal 2, response.parsed_body.dig("data", "daily_sales_trend").size
  end
end
