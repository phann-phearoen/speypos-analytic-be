class StoreSetting < ApplicationRecord
  DEFAULT_CURRENCY = "USD".freeze
  DEFAULT_LANGUAGE = "en".freeze
  DEFAULT_WEEKLY_REPORT_DAY = "sunday".freeze
  DEFAULT_WEEKLY_REPORT_TIME = "09:00".freeze
  WEEKLY_REPORT_DAYS = %w[sunday monday tuesday wednesday thursday friday saturday].freeze

  SUPPORTED_TOP_LEVEL_KEYS = %w[general notifications reports].freeze
  SUPPORTED_GENERAL_KEYS = %w[currency language].freeze
  SUPPORTED_NOTIFICATION_KEYS = %w[telegram].freeze
  SUPPORTED_TELEGRAM_KEYS = %w[enabled chat_id].freeze
  SUPPORTED_REPORT_KEYS = %w[weekly_schedule].freeze
  SUPPORTED_WEEKLY_SCHEDULE_KEYS = %w[day_of_week time].freeze

  belongs_to :store

  validates :settings, presence: true
  validate :settings_schema

  before_validation :normalize_settings

  def apply_patch(partial_settings)
    incoming = (partial_settings || {}).deep_stringify_keys
    self.settings = deep_merge_hashes(normalized_settings, incoming)
  end

  def normalized_settings
    deep_merge_hashes(default_settings, (settings || {}).deep_stringify_keys)
  end

  def currency
    normalized_settings.dig("general", "currency")
  end

  def language
    normalized_settings.dig("general", "language")
  end

  def telegram_enabled?
    normalized_settings.dig("notifications", "telegram", "enabled") == true
  end

  def telegram_chat_id
    normalized_settings.dig("notifications", "telegram", "chat_id")
  end

  def telegram_configured?
    telegram_enabled? && telegram_chat_id.present?
  end

  def weekly_report_day_of_week
    normalized_settings.dig("reports", "weekly_schedule", "day_of_week")
  end

  def weekly_report_time
    normalized_settings.dig("reports", "weekly_schedule", "time")
  end

  def weekly_report_scheduled_for?(local_time)
    return false unless local_time.respond_to?(:wday)

    day_match = local_time.wday == WEEKLY_REPORT_DAYS.index(weekly_report_day_of_week)
    hour, minute = weekly_report_time.split(":").map(&:to_i)

    day_match && local_time.hour == hour && local_time.min == minute
  end

  private

  def normalize_settings
    self.settings = canonicalize_settings(normalized_settings)
  end

  def canonicalize_settings(data)
    canonical = data.deep_dup
    telegram = canonical.dig("notifications", "telegram")
    if telegram.is_a?(Hash)
      telegram["enabled"] = ActiveModel::Type::Boolean.new.cast(telegram["enabled"])
    end

    weekly_schedule = canonical.dig("reports", "weekly_schedule")
    if weekly_schedule.is_a?(Hash)
      weekly_schedule["day_of_week"] = weekly_schedule["day_of_week"].to_s.downcase if weekly_schedule.key?("day_of_week")
      weekly_schedule["time"] = normalize_time_string(weekly_schedule["time"])
    end

    canonical
  end

  def settings_schema
    data = normalized_settings

    validate_allowed_keys(data.keys, SUPPORTED_TOP_LEVEL_KEYS, "settings")

    general = data["general"]
    if !general.is_a?(Hash)
      errors.add(:settings, "general must be an object")
    else
      validate_allowed_keys(general.keys, SUPPORTED_GENERAL_KEYS, "settings.general")
      validate_currency(general["currency"])
      validate_language(general["language"])
    end

    notifications = data["notifications"]
    if !notifications.is_a?(Hash)
      errors.add(:settings, "notifications must be an object")
      return
    end

    validate_allowed_keys(notifications.keys, SUPPORTED_NOTIFICATION_KEYS, "settings.notifications")
    validate_telegram(notifications["telegram"])

    reports = data["reports"]
    if !reports.is_a?(Hash)
      errors.add(:settings, "reports must be an object")
      return
    end

    validate_allowed_keys(reports.keys, SUPPORTED_REPORT_KEYS, "settings.reports")
    validate_weekly_schedule(reports["weekly_schedule"])
  end

  def validate_telegram(telegram)
    if !telegram.is_a?(Hash)
      errors.add(:settings, "notifications.telegram must be an object")
      return
    end

    validate_allowed_keys(telegram.keys, SUPPORTED_TELEGRAM_KEYS, "settings.notifications.telegram")

    enabled = telegram["enabled"]
    chat_id = telegram["chat_id"]

    errors.add(:settings, "notifications.telegram.enabled must be true or false") unless [true, false].include?(enabled)
    errors.add(:settings, "notifications.telegram.chat_id is required when telegram is enabled") if enabled && chat_id.blank?
  end

  def validate_weekly_schedule(weekly_schedule)
    if !weekly_schedule.is_a?(Hash)
      errors.add(:settings, "reports.weekly_schedule must be an object")
      return
    end

    validate_allowed_keys(weekly_schedule.keys, SUPPORTED_WEEKLY_SCHEDULE_KEYS, "settings.reports.weekly_schedule")

    day_of_week = weekly_schedule["day_of_week"]
    unless day_of_week.is_a?(String) && WEEKLY_REPORT_DAYS.include?(day_of_week)
      errors.add(:settings, "reports.weekly_schedule.day_of_week must be one of: #{WEEKLY_REPORT_DAYS.join(", ")}")
    end

    time = weekly_schedule["time"]
    unless time.is_a?(String) && time.match?(/\A(?:[01]\d|2[0-3]):[0-5]\d\z/)
      errors.add(:settings, "reports.weekly_schedule.time must be in HH:MM 24-hour format")
    end
  end

  def validate_currency(currency)
    unless currency.is_a?(String) && currency.match?(/\A[A-Z]{3}\z/)
      errors.add(:settings, "general.currency must be a 3-letter uppercase ISO code")
    end
  end

  def validate_language(language)
    unless language.is_a?(String) && language.match?(/\A[a-z]{2}(?:-[A-Z]{2})?\z/)
      errors.add(:settings, "general.language must be a locale like en or en-US")
    end
  end

  def validate_allowed_keys(keys, allowed_keys, scope)
    unknown_keys = keys - allowed_keys
    return if unknown_keys.empty?

    errors.add(:settings, "#{scope} includes unsupported keys: #{unknown_keys.join(", ")}")
  end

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
      },
      "reports" => {
        "weekly_schedule" => {
          "day_of_week" => DEFAULT_WEEKLY_REPORT_DAY,
          "time" => DEFAULT_WEEKLY_REPORT_TIME
        }
      }
    }
  end

  def normalize_time_string(raw)
    return raw unless raw.is_a?(String)
    return raw unless raw.match?(/\A\d{1,2}:\d{2}\z/)

    hour, minute = raw.split(":")
    format("%02d:%02d", hour.to_i, minute.to_i)
  end

  def deep_merge_hashes(base_hash, incoming_hash)
    merged = base_hash.deep_dup

    incoming_hash.each do |key, value|
      if merged[key].is_a?(Hash) && value.is_a?(Hash)
        merged[key] = deep_merge_hashes(merged[key], value)
      else
        merged[key] = value
      end
    end

    merged
  end
end