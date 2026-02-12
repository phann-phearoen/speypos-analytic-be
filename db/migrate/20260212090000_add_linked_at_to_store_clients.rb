class AddLinkedAtToStoreClients < ActiveRecord::Migration[8.1]
  def change
    add_column :store_clients, :linked_at, :datetime
    add_index :store_clients, :linked_at
  end
end
