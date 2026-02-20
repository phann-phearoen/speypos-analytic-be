class SendTelegramNotificationJob < ApplicationJob
  class_attribute :telegram_notifier_class, default: TelegramNotifier
  queue_as :notifications

  def perform(flag_id)
    flag = AnomalyFlag.find_by(id: flag_id)
    return unless flag

    setting = flag.store.notification_setting
    return unless setting&.telegram_configured?

    bot_token = TelegramConfig.bot_token
    return if bot_token.blank?
    return if setting.last_notified_flag_id == flag.id

    notifier = telegram_notifier_class.new(bot_token: bot_token)
    delivered = notifier.deliver_flag(flag, chat_id: setting.telegram_chat_id)

    setting.update_column(:last_notified_flag_id, flag.id) if delivered
  end
end
