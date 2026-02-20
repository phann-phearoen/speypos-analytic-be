class AllowStoreOwnersMultipleStores < ActiveRecord::Migration[8.1]
  def up
    remove_index :stores, name: "index_stores_on_owner_user_id" if index_exists?(:stores, name: "index_stores_on_owner_user_id")
    add_index :stores, :owner_user_id, name: "index_stores_on_owner_user_id" unless index_exists?(:stores, :owner_user_id, name: "index_stores_on_owner_user_id")
  end

  def down
    remove_index :stores, name: "index_stores_on_owner_user_id" if index_exists?(:stores, name: "index_stores_on_owner_user_id")
    add_index :stores, :owner_user_id, unique: true, name: "index_stores_on_owner_user_id" unless index_exists?(:stores, :owner_user_id, name: "index_stores_on_owner_user_id", unique: true)
  end
end
