require "test_helper"

class IngredientAuditSessionTest < ActiveSupport::TestCase
  fixtures :stores, :ingredient_trackers, :menu_item_projections, :menu_item_tracker_mappings, :events, :event_batches, :ingredient_audit_sessions, :inventory_movements

  test "calculates expected_consumption correctly" do
    session = ingredient_audit_sessions(:active_coffee_audit)

    assert_in_delta 3.0, session.expected_consumption.to_f, 0.0001
  end

  test "calculates manual_inflows correctly" do
    session = ingredient_audit_sessions(:active_coffee_audit)
    tracker = ingredient_trackers(:one)

    InventoryMovement.create!(
      store: stores(:one),
      ingredient_tracker: tracker,
      audit_session: session,
      movement_type: "inflow",
      quantity: 2.5,
      occurred_at: Time.current,
      source: "manual"
    )

    assert_in_delta 2.5, session.manual_inflows.to_f, 0.0001
  end

  test "calculates estimated_remaining correctly" do
    session = ingredient_audit_sessions(:active_coffee_audit)
    tracker = ingredient_trackers(:one)

    InventoryMovement.create!(
      store: stores(:one),
      ingredient_tracker: tracker,
      audit_session: session,
      movement_type: "inflow",
      quantity: 1.0,
      occurred_at: Time.current,
      source: "manual"
    )

    assert_in_delta 8.0, session.estimated_remaining.to_f, 0.0001
  end

  test "ignores orders before start_date" do
    tracker = ingredient_trackers(:one)
    ingredient_audit_sessions(:active_coffee_audit).update!(active: false, ended_at: Time.current)
    session = tracker.ingredient_audit_sessions.create!(
      start_date: Time.zone.parse("2026-02-03 08:30:01"),
      initial_quantity: 5,
      active: true
    )

    assert_in_delta 1.0, session.expected_consumption.to_f, 0.0001
  end

  test "ignores orders after ended_at" do
    session = ingredient_audit_sessions(:ended_coffee_audit)

    assert_in_delta 2.0, session.expected_consumption.to_f, 0.0001
  end

  test "no orders returns zero consumption" do
    tracker = ingredient_trackers(:two)
    session = tracker.ingredient_audit_sessions.create!(
      start_date: Time.zone.parse("2026-02-04 00:00:00"),
      initial_quantity: 4,
      active: true
    )

    assert_equal 0, session.expected_consumption.to_f
  end

  test "no mappings returns zero consumption" do
    tracker = ingredient_trackers(:two)
    session = tracker.ingredient_audit_sessions.create!(
      start_date: Time.zone.parse("2026-02-01 00:00:00"),
      initial_quantity: 4,
      active: true
    )

    assert_equal 0, session.expected_consumption.to_f
  end

  test "supports multiple inflows" do
    session = ingredient_audit_sessions(:active_coffee_audit)
    tracker = ingredient_trackers(:one)

    InventoryMovement.create!(store: stores(:one), ingredient_tracker: tracker, audit_session: session, movement_type: "inflow", quantity: 1.5, occurred_at: Time.current, source: "manual")
    InventoryMovement.create!(store: stores(:one), ingredient_tracker: tracker, audit_session: session, movement_type: "inflow", quantity: 0.5, occurred_at: Time.current, source: "manual")

    assert_in_delta 2.0, session.manual_inflows.to_f, 0.0001
  end
end
