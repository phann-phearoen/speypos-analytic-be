module IngredientAudit
  class ConsumptionCalculator
    def initialize(audit_session:)
      @audit_session = audit_session
    end

    def call
      total = BigDecimal("0")
      events_scope.find_each(batch_size: 100) do |event|
        items = event.payload["items"]
        next unless items.is_a?(Array)

        items.each do |item|
          external_id = (item["menu_item_id"] || item["external_menu_item_id"]).to_s
          next if external_id.blank?

          mapping_quantity = mapping_quantities[external_id]
          next if mapping_quantity.nil?

          item_quantity = to_decimal(item["quantity"]) || BigDecimal("1")
          total += item_quantity * mapping_quantity
        end
      end

      total
    end

    private

    attr_reader :audit_session

    def events_scope
      scope = store.events.where(event_type: "ORDER_CREATED")
      scope = scope.where("occurred_at >= ?", audit_session.start_date)
      scope = scope.where("occurred_at <= ?", audit_session.window_end)
      scope
    end

    def mapping_quantities
      @mapping_quantities ||= begin
        mappings = MenuItemTrackerMapping
          .joins(:menu_item_projection)
          .where(ingredient_tracker_id: audit_session.ingredient_tracker_id)
          .where(menu_item_projections: { store_id: store.id })
          .select("menu_item_projections.external_menu_item_id AS external_menu_item_id", "menu_item_tracker_mappings.quantity AS quantity")

        mappings.each_with_object({}) do |mapping, totals|
          external_id = mapping.external_menu_item_id.to_s
          quantity = to_decimal(mapping.quantity) || BigDecimal("0")
          totals[external_id] = (totals[external_id] || BigDecimal("0")) + quantity
        end
      end
    end

    def store
      @store ||= audit_session.ingredient_tracker.store
    end

    def to_decimal(value)
      BigDecimal(value.to_s)
    rescue ArgumentError, TypeError
      nil
    end
  end
end
