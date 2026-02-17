class Event < ApplicationRecord
  belongs_to :store
  belongs_to :event_batch

  EVENT_TYPES = %w[ORDER_CREATED SHIFT_CLOSED INVENTORY_ADDED INVENTORY_REMOVED INVENTORY_ADJUSTED].freeze

  validates :event_type, presence: true, inclusion: { in: EVENT_TYPES }
  validates :payload, presence: true
  validates :occurred_at, presence: true
  validate :store_matches_batch
  validate :payload_shape
  validate :ingredient_tracker_exists_for_store

  before_update :prevent_mutation
  before_destroy :prevent_mutation
  after_create_commit :materialize_inventory_movement, if: :inventory_event?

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

  def ingredient_tracker_exists_for_store
    return unless inventory_event?
    return if payload["ingredient_tracker_id"].nil? || store_id.nil?

    tracker = IngredientTracker.find_by(id: payload["ingredient_tracker_id"], store_id: store_id)
    add_payload_error(:ingredient_tracker_id, "is invalid for this store") unless tracker
  end

  def inventory_event?
    %w[INVENTORY_ADDED INVENTORY_REMOVED INVENTORY_ADJUSTED].include?(event_type)
  end

  def materialize_inventory_movement
    tracker = IngredientTracker.find_by(id: payload["ingredient_tracker_id"], store_id: store_id)
    return unless tracker

    qty = to_decimal(payload["quantity"])
    return unless qty && qty.positive?

    movement_type = case event_type
                    when "INVENTORY_ADDED" then "inflow"
                    when "INVENTORY_REMOVED" then "adjustment"
                    when "INVENTORY_ADJUSTED" then "adjustment"
                    end

    signed_qty = movement_type == "inflow" ? qty : -qty

    InventoryMovement.create!(
      store: store,
      ingredient_tracker: tracker,
      movement_type: movement_type,
      quantity: signed_qty,
      occurred_at: occurred_at,
      source: "pos_event"
    )
  end

  def to_decimal(value)
    BigDecimal(value.to_s)
  rescue ArgumentError, TypeError
    nil
  end

  def add_payload_error(key, message)
    errors.add(:payload, "#{key} #{message}")
  end
end
