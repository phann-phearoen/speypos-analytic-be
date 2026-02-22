class InventoryMovement < ApplicationRecord
  MOVEMENT_TYPES = %w[inflow].freeze

  belongs_to :store
  belongs_to :ingredient_tracker
  belongs_to :audit_session, class_name: "IngredientAuditSession", optional: true

  validates :movement_type, presence: true, inclusion: { in: MOVEMENT_TYPES }
  validates :quantity, presence: true, numericality: true
  validates :occurred_at, presence: true
  validate :stores_align
  validate :audit_session_consistency
  validate :quantity_positive_for_inflow

  before_update :prevent_mutation
  before_destroy :prevent_mutation

  private

  def stores_align
    return unless store && ingredient_tracker

    if store_id != ingredient_tracker.store_id
      errors.add(:base, "Store must match ingredient tracker store")
    end
  end

  def audit_session_consistency
    return unless audit_session

    if ingredient_tracker_id != audit_session.ingredient_tracker_id
      errors.add(:audit_session, "must belong to the same ingredient tracker")
    end

    unless audit_session.active?
      errors.add(:audit_session, "must be active")
    end

    if store_id != audit_session.ingredient_tracker.store_id
      errors.add(:audit_session, "must belong to the same store")
    end
  end

  def quantity_positive_for_inflow
    return if quantity.nil? || movement_type.blank?

    value = BigDecimal(quantity.to_s)

    if value <= 0
      errors.add(:quantity, "must be positive for inflow")
    end
  rescue ArgumentError
    errors.add(:quantity, "is not a number")
  end

  # Movements are append-only to preserve history.
  def prevent_mutation
    raise ActiveRecord::ReadOnlyRecord, "Inventory movements are append-only"
  end
end
