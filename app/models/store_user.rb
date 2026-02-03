class StoreUser < ApplicationRecord
  ROLES = %w[owner manager].freeze

  belongs_to :store
  belongs_to :user

  validates :role, presence: true, inclusion: { in: ROLES }
  validates :user_id, uniqueness: { scope: :store_id }

  # A store/user pair must be unique; ownership per-store is further constrained via DB partial index.
end
