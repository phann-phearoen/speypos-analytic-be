require "test_helper"

class MenuItemTrackerMappingTest < ActiveSupport::TestCase
  fixtures :ingredient_trackers, :menu_item_projections, :menu_item_tracker_mappings

  test "stores must align" do
    mapping = MenuItemTrackerMapping.new(menu_item_projection: menu_item_projections(:one), ingredient_tracker: ingredient_trackers(:two), quantity: 1)

    refute mapping.valid?
    assert_includes mapping.errors[:base], "Menu item and ingredient must belong to the same store"
  end

  test "mappings are append-only" do
    mapping = menu_item_tracker_mappings(:one)

    assert_raises(ActiveRecord::ReadOnlyRecord) { mapping.update!(quantity: 2) }
    assert_raises(ActiveRecord::ReadOnlyRecord) { mapping.destroy }
  end
end
