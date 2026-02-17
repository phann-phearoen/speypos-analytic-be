class AnomalyFlag < ApplicationRecord
  belongs_to :store
  belongs_to :anomaly_rule
  belongs_to :event_batch
  belongs_to :ingredient_tracker, optional: true

  validates :message, presence: true
  validates :acknowledged, inclusion: { in: [true, false] }

  def acknowledge!
    update!(acknowledged: true, acknowledged_at: Time.current)
  end
end
