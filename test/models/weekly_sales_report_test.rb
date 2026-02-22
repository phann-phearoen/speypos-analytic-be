require "test_helper"

class WeeklySalesReportTest < ActiveSupport::TestCase
  fixtures :stores

  test "enforces uniqueness of week_start_date per store" do
    WeeklySalesReport.create!(
      store: stores(:one),
      week_start_date: Date.new(2026, 2, 2),
      week_end_date: Date.new(2026, 2, 8),
      total_sales_amount: 0,
      total_orders_count: 0,
      total_items_sold: 0,
      generated_at: Time.current
    )

    duplicate = WeeklySalesReport.new(
      store: stores(:one),
      week_start_date: Date.new(2026, 2, 2),
      week_end_date: Date.new(2026, 2, 8),
      total_sales_amount: 0,
      total_orders_count: 0,
      total_items_sold: 0,
      generated_at: Time.current
    )

    refute duplicate.valid?
    assert_includes duplicate.errors[:week_start_date], "has already been taken"
  end
end
