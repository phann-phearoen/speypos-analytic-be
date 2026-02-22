require "test_helper"

class GenerateWeeklySalesReportJobTest < ActiveJob::TestCase
  fixtures :stores, :events, :event_batches, :store_notification_settings, :menu_item_projections

  test "creates weekly report for stores at monday 02:00 local time" do
    stores(:one).update!(timezone: "UTC")

    assert_difference -> { WeeklySalesReport.count }, 1 do
      GenerateWeeklySalesReportJob.perform_now(Time.utc(2026, 2, 9, 2, 0, 0))
    end

    report = WeeklySalesReport.last
    assert_equal stores(:one).id, report.store_id
    assert_equal Date.new(2026, 2, 2), report.week_start_date
  end

  test "handles telegram-enabled store without crashing" do
    stores(:one).update!(timezone: "UTC")
    original = ENV["TELEGRAM_BOT_TOKEN"]
    ENV["TELEGRAM_BOT_TOKEN"] = nil

    assert_nothing_raised do
      GenerateWeeklySalesReportJob.perform_now(Time.utc(2026, 2, 9, 2, 0, 0))
    end
    assert WeeklySalesReport.where(store: stores(:one), week_start_date: Date.new(2026, 2, 2)).exists?
  ensure
    ENV["TELEGRAM_BOT_TOKEN"] = original
  end
end
