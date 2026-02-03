class User < ApplicationRecord
  has_secure_password

  has_many :store_users, dependent: :restrict_with_error
  has_many :stores, through: :store_users
  has_many :owned_stores, class_name: "Store", foreign_key: :owner_user_id, inverse_of: :owner_user

  before_validation :normalize_email

  validates :email, presence: true, uniqueness: { case_sensitive: false }
  validates :password, length: { minimum: 8 }, allow_nil: true

  private

  def normalize_email
    self.email = email.to_s.strip.downcase
  end
end
