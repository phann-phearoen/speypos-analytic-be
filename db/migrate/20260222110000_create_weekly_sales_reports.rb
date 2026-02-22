class CreateWeeklySalesReports < ActiveRecord::Migration[8.1]
  def change
    create_table :weekly_sales_reports do |t|
      t.references :store, null: false, foreign_key: true
      t.date :week_start_date, null: false
      t.date :week_end_date, null: false
      t.decimal :total_sales_amount, precision: 12, scale: 2, null: false, default: 0
      t.integer :total_orders_count, null: false, default: 0
      t.integer :total_items_sold, null: false, default: 0
      t.datetime :generated_at, null: false

      t.timestamps
    end

    add_index :weekly_sales_reports, [ :store_id, :week_start_date ], unique: true
  end
end
