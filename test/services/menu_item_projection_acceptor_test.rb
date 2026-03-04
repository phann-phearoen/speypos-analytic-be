require "test_helper"

class MenuItemProjectionAcceptorTest < ActiveSupport::TestCase
  test "creates missing projections and preserves existing names by default" do
    store = stores(:one)

    result = MenuItemProjectionAcceptor.new(store: store).accept

    assert_equal 5, result.created.size
    assert_equal 2, result.skipped.size

    cappuccino = menu_item_projections(:cappuccino_existing).reload
    assert_equal "Cappuccino V1", cappuccino.display_name
    assert_equal Time.zone.parse("2026-02-02 18:00:00"), cappuccino.first_seen_at
    assert_equal Time.zone.parse("2026-02-03 09:00:00"), cappuccino.last_seen_at

    assert MenuItemProjection.exists?(store: store, external_menu_item_id: "AMERICANO")
    assert MenuItemProjection.exists?(store: store, external_menu_item_id: "LATTE")
  end

  test "overwrites display name when flagged" do
    store = stores(:one)

    result = MenuItemProjectionAcceptor.new(store: store, overwrite_display_name: true).accept

    cappuccino = menu_item_projections(:cappuccino_existing).reload
    assert_equal "Cappuccino", cappuccino.display_name
    assert_equal 1, result.updated.size
    assert_equal 5, result.created.size
  end

  test "dry_run reports without persisting" do
    store = stores(:one)

    result = MenuItemProjectionAcceptor.new(store: store, dry_run: true).accept

    assert_equal 5, result.created.size
    assert_equal 2, result.skipped.size
    refute MenuItemProjection.exists?(store: store, external_menu_item_id: "AMERICANO", display_name: "Americano")

    cappuccino = menu_item_projections(:cappuccino_existing)
    assert_nil cappuccino.first_seen_at
    assert_nil cappuccino.last_seen_at
  end

  test "filters accepted candidates by external_menu_item_ids" do
    store = stores(:one)

    result = MenuItemProjectionAcceptor.new(
      store: store,
      dry_run: true,
      external_menu_item_ids: ["AMERICANO"]
    ).accept

    assert_equal 1, result.candidates_count
    assert_equal 1, result.created.size
    assert_equal "AMERICANO", result.created.first[:external_menu_item_id]
    assert_equal 0, result.skipped.size
  end
end
