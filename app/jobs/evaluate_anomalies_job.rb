class EvaluateAnomaliesJob < ApplicationJob
  queue_as :default

  def perform(event_batch_id)
    batch = EventBatch.find(event_batch_id)
    store = batch.store

    store.anomaly_rules.where(enabled: true).find_each do |rule|
      breach = breach_for_rule(rule, batch)
      next if breach.blank?

      Array(breach).each do |entry|
        upsert_flag_for_rule(rule: rule, batch: batch, entry: entry)
      end
    end
  end

  private

  def breach_for_rule(rule, batch)
    events = batch.events

    case rule.rule_type
    when "yield_deviation"
      threshold = rule.threshold_percent || rule.threshold_numeric
      return unless threshold

      value = events.where(event_type: "SHIFT_CLOSED").map { |e| e.payload["yield_deviation_percent"] || e.payload["yield_deviation"] }.compact.max
      return unless value
      return unless value.to_f > threshold.to_f

      "Yield deviation #{value}% exceeds threshold #{threshold}%"
    when "unusual_void_rate"
      threshold = rule.threshold_percent || rule.threshold_numeric
      return unless threshold

      value = events.where(event_type: "SHIFT_CLOSED").map { |e| e.payload["void_rate_percent"] || e.payload["void_rate"] }.compact.max
      return unless value
      return unless value.to_f > threshold.to_f

      "Void rate #{value}% exceeds threshold #{threshold}%"
    when "inventory_exhausted"
      evaluate_inventory_exhaustion(rule: rule, batch: batch)
    else
      nil
    end
  end

  def evaluate_inventory_exhaustion(rule:, batch:)
    cutoff = batch.events.maximum(:occurred_at) || batch.created_at

    events_scope = batch.store.events.where("occurred_at <= ?", cutoff)
    movements_scope = batch.store.inventory_movements.where("occurred_at <= ?", cutoff)
    threshold = rule.threshold_numeric || 0

    detector = InventoryExhaustionDetector.new(
      store: batch.store,
      events_scope: events_scope,
      movements_scope: movements_scope,
      threshold: threshold
    )

    deficits = detector.deficits
    return if deficits.empty?

    deficits.map do |result|
      {
        ingredient_tracker: result.ingredient_tracker,
        message: "Inventory exhausted for #{result.ingredient_tracker.name}: over by #{result.deficit.to_f.round(4)}"
      }
    end
  end

  def upsert_flag_for_rule(rule:, batch:, entry:)
    if entry.is_a?(Hash) && entry[:ingredient_tracker]
      flag = AnomalyFlag.find_or_initialize_by(
        store: batch.store,
        anomaly_rule: rule,
        ingredient_tracker: entry[:ingredient_tracker]
      )

      flag.event_batch = batch
      flag.message = entry[:message]
      flag.triggered_at ||= Time.current
      flag.acknowledged = false if flag.acknowledged?
      flag.save!
    else
      AnomalyFlag.find_or_create_by!(store: batch.store, anomaly_rule: rule, event_batch: batch) do |flag|
        flag.message = entry
        flag.triggered_at = Time.current
        flag.acknowledged = false
      end
    end
  end
end
