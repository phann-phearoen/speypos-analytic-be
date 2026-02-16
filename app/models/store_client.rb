require "digest"
require "securerandom"
require "active_support/security_utils"

class StoreClient < ApplicationRecord
  belongs_to :store

  validates :name, presence: true, uniqueness: { scope: :store_id, case_sensitive: false }
  validates :api_key_digest, presence: true, uniqueness: true

  before_validation :ensure_api_key_digest

  # POS clients are non-human identities; api_key_digest must stay unique and present for auth.

  class << self
    def digest(raw_key)
      Digest::SHA256.hexdigest(raw_key)
    end
  end

  def rotate_api_key!
    generate_api_key!
    save!
    plaintext_api_key
  end

  def revoke!
    update!(revoked_at: Time.current)
  end

  def authenticate_api_key(raw_key)
    return false if raw_key.blank?

    ActiveSupport::SecurityUtils.secure_compare(self.class.digest(raw_key), api_key_digest)
  end

  def plaintext_api_key
    @plaintext_api_key
  end

  private

  def ensure_api_key_digest
    generate_api_key! if api_key_digest.blank?
  end

  def generate_api_key!
    token = SecureRandom.hex(32)
    self.api_key_digest = self.class.digest(token)
    @plaintext_api_key = token
  end
end
