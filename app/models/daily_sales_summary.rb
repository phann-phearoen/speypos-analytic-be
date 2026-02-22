class DailySalesSummary < ApplicationRecord
  belongs_to :store

  validates :business_date, presence: true, uniqueness: { scope: :store_id }
  validates :total_sales_amount, numericality: true
  validates :total_orders_count, :total_items_sold, numericality: { only_integer: true, greater_than_or_equal_to: 0 }
end
