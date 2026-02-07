class AnomalyFlag < ApplicationRecord
  belongs_to :store
  belongs_to :anomaly_rule
  belongs_to :event_batch

  validates :message, presence: true
end
