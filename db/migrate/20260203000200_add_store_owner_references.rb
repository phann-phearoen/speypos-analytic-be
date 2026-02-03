class AddStoreOwnerReferences < ActiveRecord::Migration[8.1]
  class MigrationStore < ActiveRecord::Base
    self.table_name = "stores"
    self.inheritance_column = :_type_disabled
  end

  class MigrationStoreUser < ActiveRecord::Base
    self.table_name = "store_users"
    self.inheritance_column = :_type_disabled
  end

  def up
    add_reference :stores, :owner_user, null: true, index: false, foreign_key: { to_table: :users }

    add_index :store_users, :store_id, unique: true, where: "role = 'owner'", name: "index_store_users_on_store_owner_role"

    # Ensure only the unique index exists; drop any default non-unique index that may have been created previously.
    remove_index :stores, column: :owner_user_id if index_exists?(:stores, :owner_user_id)
    add_index :stores, :owner_user_id, unique: true, name: "index_stores_on_owner_user_id"

    MigrationStore.reset_column_information
    MigrationStoreUser.reset_column_information

    MigrationStore.find_each do |store|
      owner_store_user = MigrationStoreUser.find_by(store_id: store.id, role: "owner")
      raise ActiveRecord::MigrationError, "Store #{store.id} is missing an owner store_user" unless owner_store_user

      store.update_columns(owner_user_id: owner_store_user.user_id)
    end

    change_column_null :stores, :owner_user_id, false
  end

  def down
    remove_index :stores, name: "index_stores_on_owner_user_id"
    remove_index :store_users, name: "index_store_users_on_store_owner_role"
    remove_reference :stores, :owner_user, foreign_key: { to_table: :users }
  end
end
