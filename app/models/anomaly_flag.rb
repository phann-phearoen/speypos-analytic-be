class AnomalyFlag < ApplicationRecord
  belongs_to :store
  belongs_to :anomaly_rule
  belongs_to :event_batch
  belongs_to :ingredient_tracker, optional: true

  validates :message, presence: true
  validates :acknowledged, inclusion: { in: [true, false] }

  after_commit :enqueue_notification_delivery, on: :create

  def acknowledge!
    update!(acknowledged: true, acknowledged_at: Time.current)
  end

  private

  def enqueue_notification_delivery
    setting = store.notification_setting
    return unless setting&.telegram_configured?

    SendTelegramNotificationJob.perform_later(id)
  end
end
