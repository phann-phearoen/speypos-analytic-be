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

  test "order_created requires total numeric" do
    event = Event.new(store: stores(:one), event_batch: event_batches(:one), event_type: "ORDER_CREATED", payload: { total: "abc" }, occurred_at: Time.current)

    refute event.valid?
    assert_includes event.errors[:payload], "total must be a number"
  end

  test "shift_closed requires yield deviation" do
    event = Event.new(store: stores(:one), event_batch: event_batches(:one), event_type: "SHIFT_CLOSED", payload: {}, occurred_at: Time.current)

    refute event.valid?
    assert_includes event.errors[:payload], "yield_deviation_percent is required"
  end

  test "inventory events require quantity and tracker" do
    event = Event.new(store: stores(:one), event_batch: event_batches(:one), event_type: "INVENTORY_ADDED", payload: { quantity: nil }, occurred_at: Time.current)

    refute event.valid?
    assert_includes event.errors[:payload], "quantity is required"
    assert_includes event.errors[:payload], "ingredient_tracker_id is required"
  end
end
