require "test_helper"

class WeeklyMenuItemSaleTest < ActiveSupport::TestCase
  fixtures :stores, :menu_item_projections

  test "enforces uniqueness of menu item per weekly report" do
    report = WeeklySalesReport.create!(
      store: stores(:one),
      week_start_date: Date.new(2026, 2, 2),
      week_end_date: Date.new(2026, 2, 8),
      total_sales_amount: 0,
      total_orders_count: 0,
      total_items_sold: 0,
      generated_at: Time.current
    )

    WeeklyMenuItemSale.create!(
      weekly_sales_report: report,
      menu_item_projection: menu_item_projections(:cappuccino_existing),
      quantity_sold: 1,
      total_sales_amount: 100
    )

    duplicate = WeeklyMenuItemSale.new(
      weekly_sales_report: report,
      menu_item_projection: menu_item_projections(:cappuccino_existing),
      quantity_sold: 2,
      total_sales_amount: 200
    )

    refute duplicate.valid?
    assert_includes duplicate.errors[:menu_item_projection_id], "has already been taken"
  end
end
