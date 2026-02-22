class Event < ApplicationRecord
  belongs_to :store
  belongs_to :event_batch

  EVENT_TYPES = %w[ORDER_CREATED SHIFT_CLOSED INVENTORY_ADDED INVENTORY_REMOVED INVENTORY_ADJUSTED].freeze

  validates :event_type, presence: true, inclusion: { in: EVENT_TYPES }
  validates :payload, presence: true
  validates :occurred_at, presence: true
  validate :store_matches_batch
  validate :payload_shape

  before_update :prevent_mutation
  before_destroy :prevent_mutation
  after_create_commit :enqueue_daily_summary_refresh, if: :order_created?

  private

  def store_matches_batch
    return unless event_batch && store_id

    errors.add(:store_id, "must match event batch store") if store_id != event_batch.store_id
  end

  # Events are append-only; prevent updates and deletes.
  def prevent_mutation
    raise ActiveRecord::ReadOnlyRecord, "Events are append-only"
  end

  def payload_shape
    case event_type
    when "ORDER_CREATED"
      validate_numeric!(:total)
      validate_optional_numeric(:void_rate_percent)
    when "SHIFT_CLOSED"
      validate_optional_numeric(:yield_deviation_percent)
      validate_optional_numeric(:yield_deviation)
      validate_optional_numeric(:void_rate_percent)
    end
  end

  def validate_numeric!(key)
    value = payload[key.to_s]
    return add_payload_error(key, "is required") if value.nil?
    add_payload_error(key, "must be a number") unless numeric?(value)
  end

  def validate_optional_numeric(key)
    value = payload[key.to_s]
    return if value.nil?
    add_payload_error(key, "must be a number") unless numeric?(value)
  end

  def numeric?(value)
    Float(value)
    true
  rescue ArgumentError, TypeError
    false
  end

  def add_payload_error(key, message)
    errors.add(:payload, "#{key} #{message}")
  end

  def order_created?
    event_type == "ORDER_CREATED"
  end

  def enqueue_daily_summary_refresh
    RefreshDailySalesSummaryJob.perform_later(id)
  rescue StandardError => e
    Rails.logger.error("daily_summary_enqueue_error event_id=#{id} error=#{e.class}: #{e.message}")
  end
end
