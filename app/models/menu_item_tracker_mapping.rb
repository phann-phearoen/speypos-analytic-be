class MenuItemTrackerMapping < ApplicationRecord
  belongs_to :menu_item_projection
  belongs_to :ingredient_tracker

  validates :quantity, presence: true, numericality: { greater_than: 0 }
  validate :stores_align

  before_update :prevent_mutation
  before_destroy :prevent_mutation

  private

  def stores_align
    return unless menu_item_projection && ingredient_tracker

    if menu_item_projection.store_id != ingredient_tracker.store_id
      errors.add(:base, "Menu item and ingredient must belong to the same store")
    end
  end

  # Mappings are append-only to preserve historical yield interpretations.
  def prevent_mutation
    raise ActiveRecord::ReadOnlyRecord, "Mappings are append-only"
  end
end
