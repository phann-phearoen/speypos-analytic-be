class CleanupDuplicateUniqueIndexes < ActiveRecord::Migration[8.1]
  def change
    remove_index :ingredient_trackers, name: "index_trackers_on_store_and_name", if_exists: true
    remove_index :menu_item_projections, name: "index_projections_on_store_and_external_id", if_exists: true
  end
end
