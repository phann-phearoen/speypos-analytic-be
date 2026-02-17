class InventoryExhaustionDetector
  Result = Struct.new(:ingredient_tracker, :available, :consumed, :deficit, keyword_init: true)

  def initialize(store:, events_scope:, movements_scope:, threshold: 0)
    @store = store
    @events_scope = events_scope
    @movements_scope = movements_scope
    @threshold = BigDecimal(threshold.to_s)
    @projection_index = build_projection_index
  end

  def deficits
    consumption = consumption_by_tracker
    availability = movements_by_tracker

    consumption.each_with_object([]) do |(tracker_id, used), results|
      available = availability[tracker_id] || BigDecimal("0")
      deficit = used - available
      next unless deficit > threshold

      tracker = ingredient_trackers_by_id[tracker_id]
      next unless tracker

      results << Result.new(
        ingredient_tracker: tracker,
        available: available,
        consumed: used,
        deficit: deficit
      )
    end
  end

  private

  attr_reader :store, :events_scope, :movements_scope, :threshold, :projection_index

  def movements_by_tracker
    movements_scope.group(:ingredient_tracker_id).sum(:quantity).transform_values { |q| BigDecimal(q.to_s) }
  end

  def consumption_by_tracker
    totals = Hash.new { |h, k| h[k] = BigDecimal("0") }

    events_scope.where(event_type: "ORDER_CREATED").find_each(batch_size: 100) do |event|
      items = event.payload["items"]
      next unless items.is_a?(Array)

      items.each do |item|
        external_id = item["menu_item_id"] || item["external_menu_item_id"]
        next if external_id.nil?

        projection = projection_index[external_id.to_s]
        next unless projection

        item_qty = to_decimal(item["quantity"]) || BigDecimal("1")
        projection.menu_item_tracker_mappings.each do |mapping|
          raw_usage = item_qty * BigDecimal(mapping.quantity.to_s)
          totals[mapping.ingredient_tracker_id] += adjust_for_yield(mapping, raw_usage)
        end
      end
    end

    totals
  end

  def adjust_for_yield(mapping, raw_usage)
    config = mapping.ingredient_tracker.inventory_yield_config
    return raw_usage unless config&.expected_output_per_unit.present?

    expected = BigDecimal(config.expected_output_per_unit.to_s)
    return raw_usage if expected <= 0

    raw_usage / expected
  rescue ArgumentError
    raw_usage
  end

  def to_decimal(value)
    BigDecimal(value.to_s)
  rescue ArgumentError, TypeError
    nil
  end

  def ingredient_trackers_by_id
    @ingredient_trackers_by_id ||= store.ingredient_trackers.index_by(&:id)
  end

  def build_projection_index
    store.menu_item_projections
         .includes(menu_item_tracker_mappings: { ingredient_tracker: :inventory_yield_config })
         .index_by(&:external_menu_item_id)
  end
end
