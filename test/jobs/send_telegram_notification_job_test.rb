require "test_helper"

class SendTelegramNotificationJobTest < ActiveJob::TestCase
  fixtures :stores, :store_notification_settings, :anomaly_rules, :event_batches, :users

  class FakeNotifier
    class << self
      attr_accessor :last_instance
    end

    attr_reader :deliveries, :bot_token

    def initialize(bot_token:)
      @bot_token = bot_token
      @deliveries = []
      self.class.last_instance = self
    end

    def deliver_flag(flag, chat_id:)
      deliveries << [flag, chat_id]
      true
    end
  end

  class NoCallNotifier
    def initialize(*); end
    def deliver_flag(*)
      raise "should not run"
    end
  end

  def with_env(vars)
    previous = {}
    vars.each do |key, value|
      previous[key] = ENV[key]
      ENV[key] = value
    end
    yield
  ensure
    previous.each do |key, value|
      value.nil? ? ENV.delete(key) : ENV[key] = value
    end
  end

  def with_notifier(klass)
    original = SendTelegramNotificationJob.telegram_notifier_class
    SendTelegramNotificationJob.telegram_notifier_class = klass
    yield
  ensure
    SendTelegramNotificationJob.telegram_notifier_class = original
  end

  test "delivers and records flag id when configured" do
    store = stores(:one)
    setting = store_notification_settings(:store_one_notifications)
    flag = AnomalyFlag.create!(store: store, anomaly_rule: anomaly_rules(:one), event_batch: event_batches(:order_batch), message: "Alert message", triggered_at: Time.current)

    with_env("TELEGRAM_BOT_TOKEN" => "token") do
      with_notifier(FakeNotifier) do
        SendTelegramNotificationJob.perform_now(flag.id)
      end
    end

    notifier_instance = FakeNotifier.last_instance
    assert_equal [[flag, setting.telegram_chat_id]], notifier_instance.deliveries
    assert_equal flag.id, setting.reload.last_notified_flag_id
  end

  test "skips when setting is not configured" do
    store = stores(:two)
    flag = AnomalyFlag.create!(store: store, anomaly_rule: anomaly_rules(:two), event_batch: event_batches(:two), message: "Disabled", triggered_at: Time.current)

    with_env("TELEGRAM_BOT_TOKEN" => "token") do
      with_notifier(NoCallNotifier) do
        SendTelegramNotificationJob.perform_now(flag.id)
      end
    end
  rescue RuntimeError => e
    flunk e.message
  ensure
    setting = store.notification_setting
    assert_nil setting&.last_notified_flag_id
  end

  test "does not resend the same flag twice" do
    store = stores(:one)
    setting = store_notification_settings(:store_one_notifications)
    flag = AnomalyFlag.create!(store: store, anomaly_rule: anomaly_rules(:one), event_batch: event_batches(:order_batch), message: "Alert", triggered_at: Time.current)
    setting.update!(last_notified_flag_id: flag.id)

    with_env("TELEGRAM_BOT_TOKEN" => "token") do
      with_notifier(NoCallNotifier) do
        SendTelegramNotificationJob.perform_now(flag.id)
      end
    end
  rescue RuntimeError => e
    flunk e.message
  ensure
    assert_equal flag.id, setting.reload.last_notified_flag_id
  end
end
