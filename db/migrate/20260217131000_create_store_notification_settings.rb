class CreateStoreNotificationSettings < ActiveRecord::Migration[8.1]
  def change
    create_table :store_notification_settings do |t|
      t.references :store, null: false, foreign_key: true, index: { unique: true }
      t.boolean :telegram_enabled, default: false, null: false
      t.string :telegram_chat_id
      t.bigint :last_notified_flag_id

      t.timestamps
    end

    add_index :store_notification_settings, :last_notified_flag_id
  end
end
