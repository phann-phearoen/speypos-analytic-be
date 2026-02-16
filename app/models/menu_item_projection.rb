class MenuItemProjection < ApplicationRecord
  belongs_to :store
  belongs_to :created_from_batch, class_name: "EventBatch", optional: true

  has_many :menu_item_tracker_mappings, dependent: :restrict_with_error
  has_many :ingredient_trackers, through: :menu_item_tracker_mappings

  validates :external_menu_item_id, presence: true, uniqueness: { scope: :store_id }
  validates :display_name, presence: true
end
