class WeeklyMenuItemSale < ApplicationRecord
  belongs_to :weekly_sales_report
  belongs_to :menu_item_projection

  validates :quantity_sold, numericality: { only_integer: true, greater_than_or_equal_to: 0 }
  validates :total_sales_amount, numericality: true
  validates :menu_item_projection_id, uniqueness: { scope: :weekly_sales_report_id }
end
