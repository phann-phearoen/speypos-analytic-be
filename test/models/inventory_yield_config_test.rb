require "test_helper"

class InventoryYieldConfigTest < ActiveSupport::TestCase
  fixtures :ingredient_trackers, :inventory_yield_configs

  test "expected_output_per_unit must be positive" do
    tracker = ingredient_trackers(:one)
    config = InventoryYieldConfig.new(ingredient_tracker: tracker, expected_output_per_unit: 0)

    refute config.valid?
    assert_includes config.errors[:expected_output_per_unit], "must be greater than 0"
  end

  test "one config per tracker" do
    tracker = ingredient_trackers(:one)
    existing = inventory_yield_configs(:one)

    dup = InventoryYieldConfig.new(ingredient_tracker: tracker, expected_output_per_unit: 5)

    refute dup.valid?
    assert_includes dup.errors[:ingredient_tracker_id], "has already been taken"
    assert existing.valid?
  end
end
