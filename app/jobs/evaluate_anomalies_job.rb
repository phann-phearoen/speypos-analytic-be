class EvaluateAnomaliesJob < ApplicationJob
  queue_as :default

  def perform(event_batch_id)
    batch = EventBatch.find(event_batch_id)
    store = batch.store

    store.anomaly_rules.where(enabled: true).find_each do |rule|
      breach = breach_for_rule(rule, batch)
      next unless breach

      AnomalyFlag.find_or_create_by!(store: store, anomaly_rule: rule, event_batch: batch) do |flag|
        flag.message = breach
        flag.triggered_at = Time.current
        flag.acknowledged = false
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
    else
      nil
    end
  end
end
