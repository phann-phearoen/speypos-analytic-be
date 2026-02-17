require "test_helper"

class InventoryExhaustionDetectorTest < ActiveSupport::TestCase
  fixtures :stores, :events, :inventory_movements, :menu_item_tracker_mappings, :inventory_yield_configs, :menu_item_projections, :ingredient_trackers

  test "detects deficit when consumption exceeds inflow" do
    store = stores(:one)
    detector = InventoryExhaustionDetector.new(
      store: store,
      events_scope: store.events,
      movements_scope: store.inventory_movements,
      threshold: 0
    )

    deficits = detector.deficits

    assert_equal 1, deficits.size
    result = deficits.first
    assert_equal ingredient_trackers(:one), result.ingredient_tracker
    assert_in_delta 1.5, result.available.to_f, 0.0001
    assert_in_delta 3.0, result.consumed.to_f, 0.0001
    assert_in_delta 1.5, result.deficit.to_f, 0.0001
  end
end
