class StoreUser < ApplicationRecord
  belongs_to :store

  has_secure_password

  validates :email, presence: true, uniqueness: { scope: :store_id, case_sensitive: false }
  validates :password, presence: true, length: { minimum: 8 }, if: :password_digest_changed?
  validates :role, presence: true
end
