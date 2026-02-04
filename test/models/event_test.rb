require "test_helper"

class EventTest < ActiveSupport::TestCase
  fixtures :stores, :event_batches, :events

  test "store must match batch" do
    event = Event.new(store: stores(:one), event_batch: event_batches(:two), event_type: "ORDER_CREATED", payload: { total: 5 }, occurred_at: Time.current)

    refute event.valid?
    assert_includes event.errors[:store_id], "must match event batch store"
  end

  test "events are append-only" do
    event = events(:one)

    assert_raises(ActiveRecord::ReadOnlyRecord) { event.update!(payload: { total: 9 }) }
    assert_raises(ActiveRecord::ReadOnlyRecord) { event.destroy }
  end
end
