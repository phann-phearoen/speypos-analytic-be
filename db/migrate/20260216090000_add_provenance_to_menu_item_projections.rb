class AddProvenanceToMenuItemProjections < ActiveRecord::Migration[8.1]
  def change
    add_reference :menu_item_projections, :created_from_batch, null: true, foreign_key: { to_table: :event_batches }
    add_column :menu_item_projections, :first_seen_at, :datetime
    add_column :menu_item_projections, :last_seen_at, :datetime
  end
end
