class EvaluateAnomaliesJob < ApplicationJob
  queue_as :default

  def perform(event_batch_id)
    batch = EventBatch.find(event_batch_id)
    store = batch.store

    store.anomaly_rules.where(enabled: true).find_each do |rule|
      AnomalyFlag.find_or_create_by!(store: store, anomaly_rule: rule, event_batch: batch) do |flag|
        flag.message = "Rule #{rule.name} triggered for batch #{batch.id}"
        flag.triggered_at = Time.current
      end
    end
  end
end
