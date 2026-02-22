class RemoveLastNotifiedFlagFromStoreNotificationSettings < ActiveRecord::Migration[8.1]
  def change
    remove_index :store_notification_settings, :last_notified_flag_id if index_exists?(:store_notification_settings, :last_notified_flag_id)
    remove_column :store_notification_settings, :last_notified_flag_id, :bigint if column_exists?(:store_notification_settings, :last_notified_flag_id)
  end
end
