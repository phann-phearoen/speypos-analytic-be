class RemoveInventoryMovements < ActiveRecord::Migration[8.1]
  def change
    drop_table :inventory_movements do |t|
      t.references :store, null: false, foreign_key: true
      t.references :ingredient_tracker, null: false, foreign_key: true
      t.string :movement_type, null: false, default: "inflow"
      t.decimal :quantity, precision: 12, scale: 4, null: false
      t.datetime :occurred_at, null: false, default: -> { "CURRENT_TIMESTAMP" }
      t.string :source, null: false, default: "manual"
      t.references :audit_session, foreign_key: { to_table: :ingredient_audit_sessions }, null: true

      t.timestamps
    end
  end
end
