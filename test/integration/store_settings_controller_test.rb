require "test_helper"

class StoreSettingsControllerTest < ActionDispatch::IntegrationTest
  fixtures :stores, :users, :store_users, :store_settings

  test "show returns settings for owner" do
    store = stores(:one)
    owner = users(:owner_main)

    get "/stores/#{store.id}/settings", headers: auth_headers(owner)

    assert_response :success
    body = response.parsed_body.fetch("data")
    assert_equal store.id, body["store_id"]
    assert_equal "USD", body.dig("settings", "general", "currency")
    assert_equal "en", body.dig("settings", "general", "language")
    assert_equal true, body.dig("settings", "notifications", "telegram", "enabled")
    assert_equal "123456", body.dig("settings", "notifications", "telegram", "chat_id")
    assert_equal "sunday", body.dig("settings", "reports", "weekly_schedule", "day_of_week")
    assert_equal "09:00", body.dig("settings", "reports", "weekly_schedule", "time")
  end

  test "owner can patch nested settings" do
    store = stores(:one)
    owner = users(:owner_main)

    patch "/stores/#{store.id}/settings", params: {
      settings: {
        general: { currency: "KHR" },
        notifications: { telegram: { enabled: false, chat_id: "555555" } },
        reports: { weekly_schedule: { day_of_week: "monday", time: "14:30" } }
      }
    }, headers: auth_headers(owner)

    assert_response :success

    setting = store.reload.setting
    assert_equal "KHR", setting.currency
    assert_equal "en", setting.language
    assert_equal false, setting.telegram_enabled?
    assert_equal "555555", setting.telegram_chat_id
    assert_equal "monday", setting.weekly_report_day_of_week
    assert_equal "14:30", setting.weekly_report_time
  end

  test "rejects invalid weekly schedule day/time" do
    store = stores(:one)
    owner = users(:owner_main)

    patch "/stores/#{store.id}/settings", params: {
      settings: {
        reports: { weekly_schedule: { day_of_week: "funday", time: "9am" } }
      }
    }, headers: auth_headers(owner)

    assert_response :unprocessable_entity
    details = response.parsed_body.dig("errors", 0, "details")
    assert_includes details.join(" "), "day_of_week"
    assert_includes details.join(" "), "HH:MM"
  end

  test "rejects unsupported keys" do
    store = stores(:one)
    owner = users(:owner_main)

    patch "/stores/#{store.id}/settings", params: {
      settings: {
        general: { currency: "USD", decimal_separator: "," }
      }
    }, headers: auth_headers(owner)

    assert_response :unprocessable_entity
    assert_includes response.parsed_body.dig("errors", 0, "details").join(" "), "unsupported keys"
  end

  test "non-owner member cannot update" do
    store = stores(:two)
    member = users(:manager)

    patch "/stores/#{store.id}/settings", params: {
      settings: {
        notifications: { telegram: { enabled: true, chat_id: "777777" } }
      }
    }, headers: auth_headers(member)

    assert_response :forbidden
  end

  test "unauthenticated request is rejected" do
    store = stores(:one)

    get "/stores/#{store.id}/settings"

    assert_response :unauthorized
  end
end