class Store < ApplicationRecord
	has_many :store_users, dependent: :restrict_with_error, autosave: true, inverse_of: :store
	has_many :users, through: :store_users
	has_many :store_clients, dependent: :restrict_with_error
	has_many :event_batches, dependent: :restrict_with_error
	has_many :events, dependent: :restrict_with_error
	has_many :ingredient_trackers, dependent: :restrict_with_error
	has_many :inventory_movements, dependent: :restrict_with_error
	has_many :menu_item_projections, dependent: :restrict_with_error
	has_many :menu_item_tracker_mappings, through: :menu_item_projections
	has_many :weekly_sales_reports, dependent: :restrict_with_error
	has_many :daily_sales_summaries, dependent: :restrict_with_error
	has_one :notification_setting, class_name: "StoreNotificationSetting", dependent: :destroy

	belongs_to :owner_user, class_name: "User"

	validates :name, presence: true
	validates :timezone, presence: true
	validates :owner_user, presence: true
	validate :owner_membership_must_exist
	validate :owner_membership_must_match_store

	before_validation :ensure_owner_membership

	private

	def ensure_owner_membership
		return unless owner_user

		# Guarantee the designated owner has a membership record with role="owner".
		owner_link = store_users.detect { |membership| membership.user_id == owner_user_id }
		if owner_link
			owner_link.role = "owner"
		else
			store_users.build(user: owner_user, role: "owner")
		end

		# Demote any other lingering owner memberships to keep the invariant at one-per-store.
		store_users.each do |membership|
			next if membership.user_id == owner_user_id
			next unless membership.role == "owner"

			membership.role = "manager"
		end
	end

	def owner_membership_must_exist
		return unless owner_user

		has_owner_membership = store_users.any? do |membership|
			membership.user_id == owner_user_id && membership.role == "owner"
		end

		errors.add(:owner_user, "must be assigned as the store owner") unless has_owner_membership
	end

	def owner_membership_must_match_store
		return unless owner_user

		membership = store_users.find do |member|
			member.user_id == owner_user_id && member.role == "owner"
		end

		return if membership.nil? || membership.store_id.nil? || membership.store_id == id

		errors.add(:owner_user, "must belong to this store")
	end
end
