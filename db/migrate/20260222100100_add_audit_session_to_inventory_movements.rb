class AddAuditSessionToInventoryMovements < ActiveRecord::Migration[8.1]
  def change
    add_reference :inventory_movements, :audit_session, foreign_key: { to_table: :ingredient_audit_sessions }, null: true
  end
end
