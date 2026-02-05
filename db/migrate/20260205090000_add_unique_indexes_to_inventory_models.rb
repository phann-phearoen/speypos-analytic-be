class AddUniqueIndexesToInventoryModels < ActiveRecord::Migration[8.1]
  def change
    add_index :ingredient_trackers, [:store_id, :name], unique: true, name: "index_trackers_on_store_and_name"
    add_index :menu_item_projections, [:store_id, :external_menu_item_id], unique: true, name: "index_projections_on_store_and_external_id"
  end
end
