require "test_helper"

class SalesAnalyticsServiceTest < ActiveSupport::TestCase
  fixtures :stores, :events, :event_batches, :menu_item_projections

  test "returns totals, trend, top items, and unsold items" do
    store = stores(:one)
    MenuItemProjection.create!(store: store, external_menu_item_id: "AMERICANO", display_name: "Americano")
    MenuItemProjection.create!(store: store, external_menu_item_id: "LATTE", display_name: "Latte")
    MenuItemProjection.create!(store: store, external_menu_item_id: "MOCHA", display_name: "Mocha")

    (Date.new(2026, 2, 2)..Date.new(2026, 2, 3)).each do |date|
      Reports::DailySalesSummaryUpserter.new(store: store, occurred_at: Time.zone.parse("#{date} 12:00:00 UTC")).call
    end

    result = Dashboard::SalesAnalyticsService.new(
      store: store,
      start_date: Date.new(2026, 2, 2),
      end_date: Date.new(2026, 2, 3),
      top_n: 2
    ).call

    assert_in_delta 17010.0, result[:total_sales_amount].to_f, 0.001
    assert_equal 4, result[:total_orders_count]
    assert_equal 5, result[:total_items_sold]
    assert_equal 2, result[:daily_sales_trend].size
    assert_equal 2, result[:top_items].size
    assert result[:unsold_items].any? { |entry| entry[:name] == "Mocha" }
  end
end
