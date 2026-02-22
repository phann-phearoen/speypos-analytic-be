class RefreshDailySalesSummaryJob < ApplicationJob
  queue_as :default

  def perform(event_id)
    event = Event.find_by(id: event_id)
    return unless event&.event_type == "ORDER_CREATED"

    Reports::DailySalesSummaryUpserter.new(store: event.store, occurred_at: event.occurred_at).call
  end
end
