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
          total = add_menu_item_consumption(total, item)
          total = add_customization_consumption(total, item)
          total = add_topping_consumption(total, item)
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
          .select("menu_item_projections.external_menu_item_id AS external_menu_item_id", "menu_item_projections.projection_type AS projection_type", "menu_item_tracker_mappings.quantity AS quantity")

        mappings.each_with_object({}) do |mapping, totals|
          external_id = mapping.external_menu_item_id.to_s
          projection_type = mapping.projection_type.to_s
          quantity = to_decimal(mapping.quantity) || BigDecimal("0")
          key = mapping_key(projection_type, external_id)
          totals[key] = (totals[key] || BigDecimal("0")) + quantity
        end
      end
    end

    def store
      @store ||= audit_session.ingredient_tracker.store
    end

    def add_menu_item_consumption(total, item)
      external_id = (item["menu_item_id"] || item["external_menu_item_id"]).to_s
      return total if external_id.blank?

      mapping_quantity = mapping_quantities[mapping_key("menu_item", external_id)]
      return total if mapping_quantity.nil?

      item_quantity = normalized_quantity(item["quantity"])
      total + (item_quantity * mapping_quantity)
    end

    def add_customization_consumption(total, item)
      customizations = item["customizations"]
      return total if customizations.nil?
      return total unless customizations.is_a?(Array)

      customizations.reduce(total) do |running_total, customization|
        external_id = customization_external_id(customization)
        next running_total if external_id.blank?

        mapping_quantity = mapping_quantities[mapping_key("customization", external_id)]
        next running_total if mapping_quantity.nil?

        customization_quantity = normalized_quantity(customization["quantity"])
        running_total + (customization_quantity * mapping_quantity)
      end
    end

    def add_topping_consumption(total, item)
      toppings = item["toppings"]
      return total if toppings.nil?
      return total unless toppings.is_a?(Array)

      toppings.reduce(total) do |running_total, topping|
        external_id = topping_external_id(topping)
        next running_total if external_id.blank?

        mapping_quantity = mapping_quantities[mapping_key("topping", external_id)]
        next running_total if mapping_quantity.nil?

        topping_quantity = normalized_quantity(topping["quantity"])
        running_total + (topping_quantity * mapping_quantity)
      end
    end

    def customization_external_id(customization)
      external_id = customization["id"].to_s
      return external_id if external_id.present?

      name = normalize_key(customization["name"])
      value = normalize_key(customization["value"])
      return nil if name.blank? && value.blank?

      parts = [name, value].reject(&:blank?)
      "customization:#{parts.join(":")}"
    end

    def topping_external_id(topping)
      external_id = (topping["topping_option_id"] || topping["id"]).to_s
      return external_id if external_id.present?

      name = normalize_key(topping["name"])
      return nil if name.blank?

      "topping:#{name}"
    end

    def normalize_key(value)
      value.to_s.strip.downcase.gsub(/\s+/, " ")
    end

    def normalized_quantity(quantity)
      value = to_decimal(quantity)
      return BigDecimal("1") if value.nil? || value <= 0

      value
    end

    def mapping_key(projection_type, external_id)
      [projection_type, external_id]
    end

    def to_decimal(value)
      BigDecimal(value.to_s)
    rescue ArgumentError, TypeError
      nil
    end
  end
end
