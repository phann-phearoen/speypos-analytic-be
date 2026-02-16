require "set"

class MenuItemProjectionSuggester
  Candidate = Struct.new(
    :external_menu_item_id,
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
        external_id = item["menu_item_id"]
        name = item["name"]

        if external_id.blank? || name.blank?
          errors << { event_id: event.id, item_index: index, message: "menu_item_id or name missing" }
          next
        end

        occurrence = normalized_quantity(item["quantity"])
        candidate = candidates[external_id] ||= build_candidate(external_id, name, event)
        candidate[:first_seen_at] = [candidate[:first_seen_at], event.occurred_at].compact.min
        candidate[:first_source_batch_id] = event.event_batch_id if candidate[:first_seen_at] == event.occurred_at
        candidate[:occurrence_count] += occurrence
        candidate[:last_seen_at] = [candidate[:last_seen_at], event.occurred_at].compact.max
        candidate[:source_batch_ids] << event.event_batch_id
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

  def build_candidate(external_id, name, event)
    {
      external_menu_item_id: external_id,
      display_name: name,
      occurrence_count: 0,
      first_seen_at: event.occurred_at,
      last_seen_at: event.occurred_at,
      first_source_batch_id: event.event_batch_id,
      source_batch_ids: Set.new([event.event_batch_id])
    }
  end

  def normalized_quantity(quantity)
    value = quantity.to_i
    value.positive? ? value : 1
  end

  def to_structs(hash)
    hash.values.map do |candidate|
      Candidate.new(
        external_menu_item_id: candidate[:external_menu_item_id],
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
