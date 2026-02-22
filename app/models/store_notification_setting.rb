class StoreNotificationSetting < ApplicationRecord
  belongs_to :store

  validates :telegram_enabled, inclusion: { in: [true, false] }
  validates :telegram_chat_id, presence: true, if: :telegram_enabled?

  def telegram_configured?
    telegram_enabled? && telegram_chat_id.present?
  end
end
