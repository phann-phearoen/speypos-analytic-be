class IngredientAuditSession < ApplicationRecord
  belongs_to :ingredient_tracker
  has_many :inventory_movements, foreign_key: :audit_session_id, dependent: :nullify

  scope :active, -> { where(active: true) }

  validates :start_date, presence: true
  validates :initial_quantity, presence: true, numericality: true
  validate :only_one_active_session_per_tracker
  validate :ended_at_requires_inactive

  def expected_consumption
    IngredientAudit::ConsumptionCalculator.new(audit_session: self).call
  end

  def manual_inflows
    inventory_movements.where(movement_type: "inflow").sum(:quantity)
  end

  def estimated_remaining
    IngredientAudit::RemainingEstimator.new(audit_session: self).call
  end

  def window_end
    ended_at || Time.current
  end

  private

  def only_one_active_session_per_tracker
    return unless active?

    scope = self.class.where(ingredient_tracker_id: ingredient_tracker_id, active: true)
    scope = scope.where.not(id: id) if persisted?
    errors.add(:active, "already has an active session for this ingredient") if scope.exists?
  end

  def ended_at_requires_inactive
    return if ended_at.blank?
    return unless active?

    errors.add(:active, "must be false when ended_at is present")
  end
end
