class CreateStoreClients < ActiveRecord::Migration[8.1]
  def change
    create_table :store_clients do |t|
      t.references :store, null: false, foreign_key: true
      t.string :name, null: false
      t.string :api_key_digest, null: false
      t.datetime :revoked_at
      t.datetime :last_seen_at
      t.timestamps
    end

    add_index :store_clients, [:store_id, :name], unique: true, name: "index_store_clients_on_store_and_name"
    add_index :store_clients, :api_key_digest, unique: true
  end
end
