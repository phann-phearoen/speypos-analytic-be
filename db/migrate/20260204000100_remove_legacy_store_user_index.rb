class RemoveLegacyStoreUserIndex < ActiveRecord::Migration[8.1]
  def change
    if index_exists?(:store_users, :store_id, name: "index_store_users_on_store_id_and_email")
      remove_index :store_users, name: "index_store_users_on_store_id_and_email"
    end
  end
end
