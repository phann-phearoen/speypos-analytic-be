class CreateMenuItemTrackerMappings < ActiveRecord::Migration[8.1]
  def change
    create_table :menu_item_tracker_mappings do |t|
      t.references :menu_item_projection, null: false, foreign_key: true
      t.references :ingredient_tracker, null: false, foreign_key: true
      t.decimal :quantity, precision: 12, scale: 4, null: false

      t.timestamps
    end

    add_index :menu_item_tracker_mappings, %i[menu_item_projection_id ingredient_tracker_id], name: "index_menu_item_tracker_mappings_on_projection_and_tracker", unique: true
  end
end
