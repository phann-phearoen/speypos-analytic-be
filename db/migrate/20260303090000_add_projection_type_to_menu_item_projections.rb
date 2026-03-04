class AddProjectionTypeToMenuItemProjections < ActiveRecord::Migration[7.1]
  def change
    add_column :menu_item_projections, :projection_type, :string, null: false, default: "menu_item"

    execute "UPDATE menu_item_projections SET projection_type = 'menu_item' WHERE projection_type IS NULL"

    remove_index :menu_item_projections, name: "index_menu_item_projections_on_store_and_external_id"
    add_index :menu_item_projections, [:store_id, :projection_type, :external_menu_item_id], unique: true, name: "index_menu_item_projections_on_store_and_type_and_external_id"
  end
end
