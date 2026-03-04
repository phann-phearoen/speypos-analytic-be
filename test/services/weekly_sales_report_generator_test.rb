require "test_helper"

class WeeklySalesReportGeneratorTest < ActiveSupport::TestCase
  fixtures :stores, :events, :event_batches, :menu_item_projections

  test "aggregates weekly totals and item sales" do
    MenuItemProjection.create!(store: stores(:one), external_menu_item_id: "AMERICANO", display_name: "Americano")

    report = Reports::WeeklySalesReportGenerator.new(store: stores(:one), week_start_date: Date.new(2026, 2, 2)).call

    assert_equal Date.new(2026, 2, 2), report.week_start_date
    assert_equal Date.new(2026, 2, 8), report.week_end_date
    assert_in_delta 17010.0, report.total_sales_amount.to_f, 0.001
    assert_equal 4, report.total_orders_count
    assert_equal 5, report.total_items_sold

    capp = report.weekly_menu_item_sales.joins(:menu_item_projection).find_by(menu_item_projections: { external_menu_item_id: "CAPPUCCINO" })
    amer = report.weekly_menu_item_sales.joins(:menu_item_projection).find_by(menu_item_projections: { external_menu_item_id: "AMERICANO" })

    assert_equal 3, capp.quantity_sold
    assert_equal 1, amer.quantity_sold
  end

  test "is idempotent for same store and week" do
    MenuItemProjection.create!(store: stores(:one), external_menu_item_id: "AMERICANO", display_name: "Americano")

    first = Reports::WeeklySalesReportGenerator.new(store: stores(:one), week_start_date: Date.new(2026, 2, 2)).call
    second = Reports::WeeklySalesReportGenerator.new(store: stores(:one), week_start_date: Date.new(2026, 2, 2)).call

    assert_equal first.id, second.id
    assert_equal 1, WeeklySalesReport.where(store: stores(:one), week_start_date: Date.new(2026, 2, 2)).count
  end
end
