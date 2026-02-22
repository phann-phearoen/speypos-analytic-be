require "test_helper"

class EventTest < ActiveSupport::TestCase
  fixtures :stores, :event_batches, :events, :ingredient_trackers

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

  test "order_created requires total numeric" do
    event = Event.new(store: stores(:one), event_batch: event_batches(:one), event_type: "ORDER_CREATED", payload: { total: "abc" }, occurred_at: Time.current)

    refute event.valid?
    assert_includes event.errors[:payload], "total must be a number"
  end

  test "shift_closed payload is optional for audit tracking" do
    event = Event.new(store: stores(:one), event_batch: event_batches(:one), event_type: "SHIFT_CLOSED", payload: { note: "shift ended" }, occurred_at: Time.current)

    assert event.valid?
  end

  test "rejects unsupported event type" do
    event = Event.new(store: stores(:one), event_batch: event_batches(:one), event_type: "INVENTORY_ADDED", payload: { quantity: nil }, occurred_at: Time.current)

    refute event.valid?
    assert_includes event.errors[:event_type], "is not included in the list"
  end

  test "shift closed events are persisted as append-only events" do
    batch = event_batches(:one)

    assert_difference -> { Event.count }, 1 do
      Event.create!(
        store: batch.store,
        event_batch: batch,
        event_type: "SHIFT_CLOSED",
        payload: { yield_deviation_percent: 2 },
        occurred_at: Time.current
      )
    end
  end
end
