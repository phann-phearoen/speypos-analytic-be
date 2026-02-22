class WeeklySalesReport < ApplicationRecord
  belongs_to :store
  has_many :weekly_menu_item_sales, dependent: :delete_all

  validates :week_start_date, :week_end_date, :generated_at, presence: true
  validates :total_sales_amount, numericality: true
  validates :total_orders_count, :total_items_sold, numericality: { only_integer: true, greater_than_or_equal_to: 0 }
  validates :week_start_date, uniqueness: { scope: :store_id }
end
