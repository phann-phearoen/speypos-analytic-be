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

  test "inventory events must reference tracker in same store" do
    event = Event.new(
      store: stores(:one),
      event_batch: event_batches(:one),
      event_type: "INVENTORY_ADDED",
      payload: { quantity: 1, ingredient_tracker_id: ingredient_trackers(:two).id },
      occurred_at: Time.current
    )

    refute event.valid?
    assert_includes event.errors[:payload], "ingredient_tracker_id is invalid for this store"
  end

  test "inventory events materialize inventory movements" do
    tracker = ingredient_trackers(:one)
    batch = event_batches(:one)

    assert_difference -> { InventoryMovement.count }, 1 do
      Event.create!(
        store: batch.store,
        event_batch: batch,
        event_type: "INVENTORY_ADDED",
        payload: { quantity: 2, ingredient_tracker_id: tracker.id },
        occurred_at: Time.current
      )
    end

    movement = InventoryMovement.order(:created_at).last
    assert_equal tracker.id, movement.ingredient_tracker_id
    assert_equal "inflow", movement.movement_type
    assert_in_delta 2.0, movement.quantity.to_f, 0.0001
    assert_equal "pos_event", movement.source
  end
end
