class CreateUsersAndRefactorStoreUsers < ActiveRecord::Migration[8.1]
  class MigrationUser < ActiveRecord::Base
    self.table_name = "users"
    self.inheritance_column = :_type_disabled
  end

  class MigrationStoreUser < ActiveRecord::Base
    self.table_name = "store_users"
    self.inheritance_column = :_type_disabled
  end

  def up
    create_table :users do |t|
      t.string :email, null: false
      t.string :password_digest, null: false
      t.timestamps
    end

    add_index :users, "LOWER(email)", unique: true, name: "index_users_on_lower_email"

    add_reference :store_users, :user, null: true, foreign_key: true

    MigrationUser.reset_column_information
    MigrationStoreUser.reset_column_information

    MigrationStoreUser.find_each do |store_user|
      email = store_user[:email].to_s.downcase
      digest = store_user[:password_digest]

      raise ActiveRecord::MigrationError, "Missing email for store_user ##{store_user.id}" if email.blank?
      raise ActiveRecord::MigrationError, "Missing password_digest for store_user ##{store_user.id}" if digest.blank?

      user = MigrationUser.find_by(email: email)
      if user && user.password_digest != digest
        raise ActiveRecord::MigrationError, "Conflicting password_digest for user #{email}"
      end

      user ||= MigrationUser.create!(email: email, password_digest: digest)
      store_user.update_columns(user_id: user.id)
    end

    change_column_null :store_users, :user_id, false

    add_index :store_users, [:store_id, :user_id], unique: true, name: "index_store_users_on_store_and_user"

    remove_column :store_users, :email
    remove_column :store_users, :password_digest
  end

  def down
    add_column :store_users, :email, :string, null: false
    add_column :store_users, :password_digest, :string, null: false

    MigrationStoreUser.reset_column_information
    MigrationUser.reset_column_information

    MigrationStoreUser.find_each do |store_user|
      user = MigrationUser.find(store_user.user_id)
      store_user.update_columns(email: user.email, password_digest: user.password_digest)
    end

    add_index :store_users, [:store_id, :email], unique: true, name: "index_store_users_on_store_id_and_email"

    remove_index :store_users, name: "index_store_users_on_store_and_user"
    remove_reference :store_users, :user, foreign_key: true

    drop_table :users
  end
end
