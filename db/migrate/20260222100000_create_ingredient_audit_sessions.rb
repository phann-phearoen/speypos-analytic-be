class CreateIngredientAuditSessions < ActiveRecord::Migration[8.1]
  def change
    create_table :ingredient_audit_sessions do |t|
      t.references :ingredient_tracker, null: false, foreign_key: true
      t.datetime :start_date, null: false
      t.decimal :initial_quantity, precision: 12, scale: 4, null: false
      t.boolean :active, null: false, default: true
      t.datetime :ended_at

      t.timestamps
    end

    add_index :ingredient_audit_sessions, [ :ingredient_tracker_id, :active ], name: "index_audit_sessions_on_tracker_and_active"
    add_index :ingredient_audit_sessions, :start_date
  end
end
