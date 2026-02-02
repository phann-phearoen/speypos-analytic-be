class Store < ApplicationRecord
	has_many :store_users, dependent: :restrict_with_error
	has_many :event_batches, dependent: :restrict_with_error
	has_many :events, dependent: :restrict_with_error
	has_many :ingredient_trackers, dependent: :restrict_with_error
	has_many :menu_item_projections, dependent: :restrict_with_error
	has_many :menu_item_tracker_mappings, through: :menu_item_projections
	has_many :anomaly_rules, dependent: :restrict_with_error

	validates :name, presence: true
	validates :timezone, presence: true
end
