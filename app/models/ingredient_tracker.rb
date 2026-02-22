class IngredientTracker < ApplicationRecord
  belongs_to :store

  has_many :menu_item_tracker_mappings, dependent: :restrict_with_error
  has_many :menu_item_projections, through: :menu_item_tracker_mappings
  has_many :inventory_movements, dependent: :restrict_with_error
  has_many :ingredient_audit_sessions, dependent: :restrict_with_error

  validates :name, presence: true, uniqueness: { scope: :store_id, case_sensitive: false }
  validates :base_unit, presence: true
end
