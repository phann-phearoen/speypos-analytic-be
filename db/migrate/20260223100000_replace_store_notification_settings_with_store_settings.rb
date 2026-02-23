class ReplaceStoreNotificationSettingsWithStoreSettings < ActiveRecord::Migration[8.1]
  class LegacyStoreNotificationSetting < ActiveRecord::Base
    self.table_name = "store_notification_settings"
  end

  class StoreSettingRecord < ActiveRecord::Base
    self.table_name = "store_settings"
  end

  DEFAULT_CURRENCY = "USD".freeze
  DEFAULT_LANGUAGE = "en".freeze

  def up
    create_table :store_settings do |t|
      t.references :store, null: false, foreign_key: true, index: { unique: true }
      t.json :settings, null: false, default: {}

      t.timestamps
    end

    return unless table_exists?(:store_notification_settings)

    LegacyStoreNotificationSetting.find_each do |legacy_row|
      StoreSettingRecord.create!(
        store_id: legacy_row.store_id,
        settings: default_settings.merge(
          "notifications" => {
            "telegram" => {
              "enabled" => legacy_row.telegram_enabled,
              "chat_id" => legacy_row.telegram_chat_id
            }
          }
        )
      )
    end

    drop_table :store_notification_settings
  end

  def down
    create_table :store_notification_settings do |t|
      t.references :store, null: false, foreign_key: true, index: { unique: true }
      t.boolean :telegram_enabled, default: false, null: false
      t.string :telegram_chat_id

      t.timestamps
    end

    StoreSettingRecord.find_each do |setting_row|
      telegram = setting_row.settings.dig("notifications", "telegram") || {}

      LegacyStoreNotificationSetting.create!(
        store_id: setting_row.store_id,
        telegram_enabled: telegram["enabled"] == true,
        telegram_chat_id: telegram["chat_id"]
      )
    end

    drop_table :store_settings
  end

  private

  def default_settings
    {
      "general" => {
        "currency" => DEFAULT_CURRENCY,
        "language" => DEFAULT_LANGUAGE
      },
      "notifications" => {
        "telegram" => {
          "enabled" => false,
          "chat_id" => nil
        }
      }
    }
  end
end