class InventoryMovement < ApplicationRecord
  MOVEMENT_TYPES = %w[inflow adjustment outflow].freeze

  belongs_to :store
  belongs_to :ingredient_tracker

  validates :movement_type, presence: true, inclusion: { in: MOVEMENT_TYPES }
  validates :quantity, presence: true, numericality: true
  validates :occurred_at, presence: true
  validate :stores_align
  validate :quantity_sign_by_type

  before_update :prevent_mutation
  before_destroy :prevent_mutation

  private

  def stores_align
    return unless store && ingredient_tracker

    if store_id != ingredient_tracker.store_id
      errors.add(:base, "Store must match ingredient tracker store")
    end
  end

  def quantity_sign_by_type
    return if quantity.nil? || movement_type.blank?

    value = BigDecimal(quantity.to_s)

    if movement_type == "inflow" && value <= 0
      errors.add(:quantity, "must be positive for inflow")
    elsif movement_type == "adjustment" && value.zero?
      errors.add(:quantity, "cannot be zero for adjustment")
    elsif movement_type == "outflow" && value >= 0
      errors.add(:quantity, "must be negative for outflow")
    end
  rescue ArgumentError
    errors.add(:quantity, "is not a number")
  end

  # Movements are append-only to preserve history.
  def prevent_mutation
    raise ActiveRecord::ReadOnlyRecord, "Inventory movements are append-only"
  end
end
