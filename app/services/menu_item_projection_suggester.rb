require "set"

class MenuItemProjectionSuggester
  Candidate = Struct.new(
    :external_menu_item_id,
    :projection_type,
    :display_name,
    :occurrence_count,
    :first_seen_at,
    :last_seen_at,
    :first_source_batch_id,
    :source_batch_ids,
    keyword_init: true
  )

  ExtractionResult = Struct.new(:candidates, :errors, keyword_init: true)

  def initialize(store:, events_scope: nil)
    @store = store
    @events_scope = events_scope || default_events_scope
  end

  def suggestions
    candidates = {}
    errors = []

    events_scope.find_each(batch_size: 100) do |event|
      items = event.payload["items"]
      unless items.is_a?(Array)
        errors << { event_id: event.id, message: "items is not an array" }
        next
      end

      items.each_with_index do |item, index|
        add_menu_item_candidate(candidates, errors, event, item, index)
        add_customization_candidates(candidates, errors, event, item, index)
        add_topping_candidates(candidates, errors, event, item, index)
      end
    end

    ExtractionResult.new(
      candidates: to_structs(candidates),
      errors: errors
    )
  end

  private

  attr_reader :store, :events_scope

  def default_events_scope
    store.events.where(event_type: "ORDER_CREATED").order(:id)
  end

  def build_candidate(external_id, projection_type, name, event)
    {
      external_menu_item_id: external_id,
      projection_type: projection_type,
      display_name: name,
      occurrence_count: 0,
      first_seen_at: event.occurred_at,
      last_seen_at: event.occurred_at,
      first_source_batch_id: event.event_batch_id,
      source_batch_ids: Set.new([event.event_batch_id])
    }
  end

  def add_menu_item_candidate(candidates, errors, event, item, index)
    external_id = item["menu_item_id"]
    name = item["name"]

    if external_id.blank? || name.blank?
      errors << { event_id: event.id, item_index: index, message: "menu_item_id or name missing" }
      return
    end

    occurrence = normalized_quantity(item["quantity"])
    upsert_candidate(candidates, "menu_item", external_id, name, event, occurrence)
  end

  def add_customization_candidates(candidates, errors, event, item, item_index)
    customizations = item["customizations"]
    return if customizations.nil?
    unless customizations.is_a?(Array)
      errors << { event_id: event.id, item_index: item_index, message: "customizations is not an array" }
      return
    end

    customizations.each_with_index do |customization, customization_index|
      external_id = customization_external_id(customization)
      name = customization_display_name(customization)

      if external_id.blank? || name.blank?
        errors << { event_id: event.id, item_index: item_index, customization_index: customization_index, message: "customization id or name/value missing" }
        next
      end

      upsert_candidate(candidates, "customization", external_id, name, event, 1)
    end
  end

  def add_topping_candidates(candidates, errors, event, item, item_index)
    toppings = item["toppings"]
    return if toppings.nil?
    unless toppings.is_a?(Array)
      errors << { event_id: event.id, item_index: item_index, message: "toppings is not an array" }
      return
    end

    toppings.each_with_index do |topping, topping_index|
      external_id = topping_external_id(topping)
      name = topping["name"].to_s.strip

      if external_id.blank? || name.blank?
        errors << { event_id: event.id, item_index: item_index, topping_index: topping_index, message: "topping id or name missing" }
        next
      end

      occurrence = normalized_quantity(topping["quantity"])
      upsert_candidate(candidates, "topping", external_id, name, event, occurrence)
    end
  end

  def upsert_candidate(candidates, projection_type, external_id, name, event, occurrence)
    key = [projection_type, external_id]
    candidate = candidates[key] ||= build_candidate(external_id, projection_type, name, event)
    candidate[:first_seen_at] = [candidate[:first_seen_at], event.occurred_at].compact.min
    candidate[:first_source_batch_id] = event.event_batch_id if candidate[:first_seen_at] == event.occurred_at
    candidate[:occurrence_count] += occurrence
    candidate[:last_seen_at] = [candidate[:last_seen_at], event.occurred_at].compact.max
    candidate[:source_batch_ids] << event.event_batch_id
  end

  def customization_external_id(customization)
    name = normalize_key(customization["name"])
    value = normalize_key(customization["value"])
    return nil if name.blank? && value.blank?

    parts = [name, value].reject(&:blank?)
    "customization:#{parts.join(":")}"
  end

  def customization_display_name(customization)
    name = customization["name"].to_s.strip
    value = customization["value"].to_s.strip
    return name if value.blank?
    return value if name.blank?

    "#{name}: #{value}"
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
    value = quantity.to_i
    value.positive? ? value : 1
  end

  def to_structs(hash)
    hash.values.map do |candidate|
      Candidate.new(
        external_menu_item_id: candidate[:external_menu_item_id],
        projection_type: candidate[:projection_type],
        display_name: candidate[:display_name],
        occurrence_count: candidate[:occurrence_count],
        first_seen_at: candidate[:first_seen_at],
        last_seen_at: candidate[:last_seen_at],
        first_source_batch_id: candidate[:first_source_batch_id],
        source_batch_ids: candidate[:source_batch_ids].to_a
      )
    end
  end
end
