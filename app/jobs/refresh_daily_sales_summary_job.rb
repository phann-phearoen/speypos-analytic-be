class RefreshDailySalesSummaryJob < ApplicationJob
  queue_as :reports

  # Takes store_id + occurred_at ISO8601 string instead of a single event_id.
  # This decouples the job from any individual event and lets the model
  # coalesce many ORDER_CREATED callbacks into one delayed execution.
  def perform(store_id, occurred_at_iso)
    store = Store.find_by(id: store_id)
    return unless store

    occurred_at = Time.iso8601(occurred_at_iso)
    Reports::DailySalesSummaryUpserter.new(store: store, occurred_at: occurred_at).call
  end
end
