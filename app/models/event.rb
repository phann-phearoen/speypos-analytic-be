class Event < ApplicationRecord
  belongs_to :store
  belongs_to :event_batch

  EVENT_TYPES = %w[ORDER_CREATED SHIFT_CLOSED INVENTORY_ADDED INVENTORY_REMOVED INVENTORY_ADJUSTED].freeze

  validates :event_type, presence: true, inclusion: { in: EVENT_TYPES }
  validates :payload, presence: true
  validates :occurred_at, presence: true
  validate :store_matches_batch

  before_update :prevent_mutation
  before_destroy :prevent_mutation

  private

  def store_matches_batch
    return unless event_batch && store_id

    errors.add(:store_id, "must match event batch store") if store_id != event_batch.store_id
  end

  # Events are append-only; prevent updates and deletes.
  def prevent_mutation
    raise ActiveRecord::ReadOnlyRecord, "Events are append-only"
  end
end
