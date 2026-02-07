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
      validate_presence_of_any(%w[yield_deviation_percent yield_deviation])
      validate_optional_numeric(:yield_deviation_percent)
      validate_optional_numeric(:yield_deviation)
      validate_optional_numeric(:void_rate_percent)
    when "INVENTORY_ADDED", "INVENTORY_REMOVED", "INVENTORY_ADJUSTED"
      validate_numeric!(:quantity)
      validate_presence!(:ingredient_tracker_id)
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

  def validate_presence!(key)
    add_payload_error(key, "is required") if payload[key.to_s].nil?
  end

  def validate_presence_of_any(keys)
    present = keys.any? { |k| payload[k].present? }
    add_payload_error(keys.first, "is required") unless present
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
end
