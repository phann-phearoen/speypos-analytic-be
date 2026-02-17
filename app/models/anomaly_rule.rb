class AnomalyRule < ApplicationRecord
  belongs_to :store
  has_many :anomaly_flags, dependent: :destroy

  RULE_TYPES = %w[yield_deviation unusual_void_rate inventory_exhausted].freeze

  validates :name, presence: true, uniqueness: { scope: :store_id, case_sensitive: false }
  validates :rule_type, presence: true, inclusion: { in: RULE_TYPES }
  validates :enabled, inclusion: { in: [true, false] }
  validates :threshold_numeric, numericality: { greater_than_or_equal_to: 0 }, allow_nil: true
  validates :threshold_percent, numericality: { greater_than_or_equal_to: 0 }, allow_nil: true
end
