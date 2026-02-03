class StoreClient < ApplicationRecord
  belongs_to :store

  validates :name, presence: true, uniqueness: { scope: :store_id, case_sensitive: false }
  validates :api_key_digest, presence: true, uniqueness: true

  # POS clients are non-human identities; api_key_digest must stay unique and present for auth.
end
