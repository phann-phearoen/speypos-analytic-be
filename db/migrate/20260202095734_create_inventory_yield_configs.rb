class CreateInventoryYieldConfigs < ActiveRecord::Migration[8.1]
  def change
    create_table :inventory_yield_configs do |t|
      t.references :ingredient_tracker, null: false, foreign_key: true
      t.decimal :expected_output_per_unit, precision: 12, scale: 4, null: false

      t.timestamps
    end

    add_index :inventory_yield_configs, :ingredient_tracker_id, unique: true, name: "index_inventory_yield_configs_on_tracker"
  end
end
