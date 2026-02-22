require "test_helper"

class EventTest < ActiveSupport::TestCase
  fixtures :stores, :event_batches, :events, :ingredient_trackers, :inventory_movements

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

  test "inventory events are accepted without affecting stock state" do
    event = Event.new(store: stores(:one), event_batch: event_batches(:one), event_type: "INVENTORY_ADDED", payload: { quantity: nil }, occurred_at: Time.current)

    assert event.valid?
  end

  test "inventory events do not materialize inventory movements" do
    tracker = ingredient_trackers(:one)
    batch = event_batches(:one)

    assert_no_difference -> { InventoryMovement.count } do
      Event.create!(
        store: batch.store,
        event_batch: batch,
        event_type: "INVENTORY_ADDED",
        payload: { quantity: 2, ingredient_tracker_id: tracker.id },
        occurred_at: Time.current
      )
    end
  end
end
