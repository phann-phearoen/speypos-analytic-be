require "test_helper"

class TelegramReportSenderTest < ActiveSupport::TestCase
  fixtures :stores, :store_notification_settings, :menu_item_projections

  class FakeHttp
    class << self
      attr_accessor :request_count, :last_request_body, :response_class
    end

    def self.start(*_args)
      http = new
      yield(http)
    end

    def request(request)
      self.class.request_count ||= 0
      self.class.request_count += 1
      self.class.last_request_body = request.body
      (self.class.response_class || Net::HTTPSuccess).new("1.1", "200", "OK")
    end
  end

  test "formats and sends report when telegram is enabled" do
    store = stores(:one)
    report = WeeklySalesReport.create!(store: store, week_start_date: Date.new(2026, 2, 2), week_end_date: Date.new(2026, 2, 8), total_sales_amount: 100, total_orders_count: 2, total_items_sold: 3, generated_at: Time.current)
    WeeklyMenuItemSale.create!(weekly_sales_report: report, menu_item_projection: menu_item_projections(:cappuccino_existing), quantity_sold: 3, total_sales_amount: 100)

    original = ENV["TELEGRAM_BOT_TOKEN"]
    ENV["TELEGRAM_BOT_TOKEN"] = "token"
    FakeHttp.request_count = 0

    delivered = Notifications::TelegramReportSender.new(weekly_sales_report: report, http_adapter: FakeHttp).call

    assert_equal true, delivered
    assert_equal 1, FakeHttp.request_count
    assert_includes FakeHttp.last_request_body, "Weekly Sales Summary"
  ensure
    ENV["TELEGRAM_BOT_TOKEN"] = original
  end

  test "skips when telegram is disabled" do
    store = stores(:two)
    report = WeeklySalesReport.create!(store: store, week_start_date: Date.new(2026, 2, 2), week_end_date: Date.new(2026, 2, 8), total_sales_amount: 0, total_orders_count: 0, total_items_sold: 0, generated_at: Time.current)

    delivered = Notifications::TelegramReportSender.new(weekly_sales_report: report, http_adapter: FakeHttp).call

    assert_equal false, delivered
  end

  test "handles API failure gracefully" do
    store = stores(:one)
    report = WeeklySalesReport.create!(store: store, week_start_date: Date.new(2026, 2, 2), week_end_date: Date.new(2026, 2, 8), total_sales_amount: 0, total_orders_count: 0, total_items_sold: 0, generated_at: Time.current)

    broken_adapter = Class.new do
      def self.start(*_args)
        raise StandardError, "boom"
      end
    end

    original = ENV["TELEGRAM_BOT_TOKEN"]
    ENV["TELEGRAM_BOT_TOKEN"] = "token"

    delivered = Notifications::TelegramReportSender.new(weekly_sales_report: report, http_adapter: broken_adapter).call
    assert_equal false, delivered
  ensure
    ENV["TELEGRAM_BOT_TOKEN"] = original
  end
end
