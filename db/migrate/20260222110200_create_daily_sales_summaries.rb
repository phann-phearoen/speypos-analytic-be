class CreateDailySalesSummaries < ActiveRecord::Migration[8.1]
  def change
    create_table :daily_sales_summaries do |t|
      t.references :store, null: false, foreign_key: true
      t.date :business_date, null: false
      t.decimal :total_sales_amount, precision: 12, scale: 2, null: false, default: 0
      t.integer :total_orders_count, null: false, default: 0
      t.integer :total_items_sold, null: false, default: 0

      t.timestamps
    end

    add_index :daily_sales_summaries, [ :store_id, :business_date ], unique: true
  end
end
