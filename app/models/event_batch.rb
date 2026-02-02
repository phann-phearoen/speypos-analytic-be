class EventBatch < ApplicationRecord
  belongs_to :store

  has_many :events, dependent: :restrict_with_error

  enum :source, { shift_close: "shift_close", day_close: "day_close", manual: "manual" }, validate: true

  validates :business_date, presence: true
end
