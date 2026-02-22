require "test_helper"

class DailySalesSummaryTest < ActiveSupport::TestCase
  fixtures :stores

  test "enforces uniqueness of business_date per store" do
    DailySalesSummary.create!(store: stores(:one), business_date: Date.new(2026, 2, 2), total_sales_amount: 10, total_orders_count: 1, total_items_sold: 2)

    duplicate = DailySalesSummary.new(store: stores(:one), business_date: Date.new(2026, 2, 2), total_sales_amount: 11, total_orders_count: 2, total_items_sold: 3)

    refute duplicate.valid?
    assert_includes duplicate.errors[:business_date], "has already been taken"
  end
end
