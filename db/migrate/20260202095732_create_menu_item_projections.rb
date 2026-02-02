class CreateMenuItemProjections < ActiveRecord::Migration[8.1]
  def change
    create_table :menu_item_projections do |t|
      t.references :store, null: false, foreign_key: true
      t.string :external_menu_item_id, null: false
      t.string :display_name, null: false

      t.timestamps
    end

    add_index :menu_item_projections, %i[store_id external_menu_item_id], unique: true, name: "index_menu_item_projections_on_store_and_external_id"
  end
end
