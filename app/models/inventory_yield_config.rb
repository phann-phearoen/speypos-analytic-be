class InventoryYieldConfig < ApplicationRecord
  belongs_to :ingredient_tracker

  validates :expected_output_per_unit, presence: true, numericality: { greater_than: 0 }
  validates :ingredient_tracker_id, uniqueness: true
end
