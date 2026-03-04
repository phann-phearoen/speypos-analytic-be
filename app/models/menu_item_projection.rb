class MenuItemProjection < ApplicationRecord
  belongs_to :store
  belongs_to :created_from_batch, class_name: "EventBatch", optional: true

  has_many :menu_item_tracker_mappings, dependent: :restrict_with_error
  has_many :ingredient_trackers, through: :menu_item_tracker_mappings
  has_many :weekly_menu_item_sales, dependent: :restrict_with_error

  PROJECTION_TYPES = %w[menu_item customization topping].freeze

  validates :projection_type, presence: true, inclusion: { in: PROJECTION_TYPES }
  validates :external_menu_item_id, presence: true, uniqueness: { scope: %i[store_id projection_type] }
  validates :display_name, presence: true
end
