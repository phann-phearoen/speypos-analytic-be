require "test_helper"

class StoreNotificationSettingsControllerTest < ActionDispatch::IntegrationTest
  fixtures :stores, :users, :store_users, :store_notification_settings

  test "show returns settings for owner" do
    store = stores(:one)
    owner = users(:owner_main)

    get "/stores/#{store.id}/notification_setting", headers: auth_headers(owner)

    assert_response :success
    body = response.parsed_body.fetch("data")
    assert_equal store.id, body["store_id"]
    assert_equal true, body["telegram_enabled"]
    assert_equal "123456", body["telegram_chat_id"]
  end

  test "owner can update notification settings" do
    store = stores(:one)
    owner = users(:owner_main)

    patch "/stores/#{store.id}/notification_setting", params: {
      notification_setting: { telegram_enabled: false, telegram_chat_id: "555555" }
    }, headers: auth_headers(owner)

    assert_response :success
    setting = store.reload.notification_setting
    assert_equal false, setting.telegram_enabled
    assert_equal "555555", setting.telegram_chat_id
  end

  test "non-owner member cannot update" do
    store = stores(:two)
    member = users(:manager)

    patch "/stores/#{store.id}/notification_setting", params: {
      notification_setting: { telegram_enabled: true, telegram_chat_id: "777777" }
    }, headers: auth_headers(member)

    assert_response :forbidden
  end

  test "unauthenticated request is rejected" do
    store = stores(:one)

    get "/stores/#{store.id}/notification_setting"

    assert_response :unauthorized
  end
end
