class CreateWeeklyMenuItemSales < ActiveRecord::Migration[8.1]
  def change
    create_table :weekly_menu_item_sales do |t|
      t.references :weekly_sales_report, null: false, foreign_key: true
      t.references :menu_item_projection, null: false, foreign_key: true
      t.integer :quantity_sold, null: false, default: 0
      t.decimal :total_sales_amount, precision: 12, scale: 2, null: false, default: 0

      t.timestamps
    end

    add_index :weekly_menu_item_sales, [ :weekly_sales_report_id, :menu_item_projection_id ], unique: true, name: "index_weekly_item_sales_on_report_and_projection"
  end
end
