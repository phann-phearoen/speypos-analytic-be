class CreateStoreUsers < ActiveRecord::Migration[8.1]
  def change
    create_table :store_users do |t|
      t.references :store, null: false, foreign_key: true
      t.string :email, null: false
      t.string :password_digest, null: false
      t.string :role, null: false, default: "owner"

      t.timestamps
    end

    add_index :store_users, %i[store_id email], unique: true
  end
end
