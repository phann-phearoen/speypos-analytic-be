require "test_helper"

class MenuItemProjectionSuggesterTest < ActiveSupport::TestCase
  test "aggregates order events into menu item candidates" do
    store = stores(:one)

    result = MenuItemProjectionSuggester.new(store: store).suggestions

    cappuccino = result.candidates.find { |c| c.external_menu_item_id == "CAPPUCCINO" }
    americano = result.candidates.find { |c| c.external_menu_item_id == "AMERICANO" }
    latte = result.candidates.find { |c| c.external_menu_item_id == "LATTE" && c.projection_type == "menu_item" }
    custom_temp = result.candidates.find { |c| c.external_menu_item_id == "customization:temp:iced" && c.projection_type == "customization" }
    sugar = result.candidates.find { |c| c.external_menu_item_id == "customization:sugar:50%" && c.projection_type == "customization" }
    topping_shot = result.candidates.find { |c| c.external_menu_item_id == "TOP_SHOT" && c.projection_type == "topping" }
    topping_cinnamon = result.candidates.find { |c| c.external_menu_item_id == "TOP_CINNAMON" && c.projection_type == "topping" }

    assert_equal 3, cappuccino.occurrence_count
    assert_equal Time.zone.parse("2026-02-02 18:00:00"), cappuccino.first_seen_at
    assert_equal Time.zone.parse("2026-02-03 09:00:00"), cappuccino.last_seen_at
    assert_includes cappuccino.source_batch_ids, event_batches(:one).id
    assert_includes cappuccino.source_batch_ids, event_batches(:order_batch).id

    assert_equal 1, americano.occurrence_count
    assert_equal 1, latte.occurrence_count
    assert_equal 1, custom_temp.occurrence_count
    assert_equal 1, sugar.occurrence_count
    assert_equal 2, topping_shot.occurrence_count
    assert_equal 1, topping_cinnamon.occurrence_count
    assert_empty result.errors
  end
end
