class CreateInventoryMovements < ActiveRecord::Migration[8.1]
  def change
    create_table :inventory_movements do |t|
      t.references :store, null: false, foreign_key: true
      t.references :ingredient_tracker, null: false, foreign_key: true
      t.string :movement_type, null: false, default: "inflow"
      t.decimal :quantity, precision: 12, scale: 4, null: false
      t.datetime :occurred_at, null: false, default: -> { "CURRENT_TIMESTAMP" }
      t.string :source, null: false, default: "manual"

      t.timestamps
    end

    add_index :inventory_movements, [:store_id, :occurred_at]
    add_index :inventory_movements, [:ingredient_tracker_id, :occurred_at]
  end
end
