require "test_helper"

class EvaluateAnomaliesJobTest < ActiveJob::TestCase
  fixtures :event_batches, :anomaly_rules, :stores, :inventory_movements, :events, :menu_item_tracker_mappings, :inventory_yield_configs, :menu_item_projections, :ingredient_trackers

  test "creates flags for enabled rules" do
    batch = event_batches(:one)
    AnomalyFlag.delete_all
    anomaly_rules(:inventory_exhausted).update!(enabled: false)

    assert_difference -> { AnomalyFlag.count }, 1 do
      EvaluateAnomaliesJob.perform_now(batch.id)
    end

    flag = AnomalyFlag.last
    assert_equal batch.store_id, flag.store_id
    assert_equal anomaly_rules(:one).id, flag.anomaly_rule_id
    assert_equal batch.id, flag.event_batch_id
    assert_includes flag.message, "Yield deviation"
  end

  test "does not flag when below threshold" do
    batch = event_batches(:one)
    AnomalyFlag.delete_all
    rule = anomaly_rules(:one)
    rule.update!(threshold_percent: 30)
    anomaly_rules(:inventory_exhausted).update!(enabled: false)

    assert_no_difference -> { AnomalyFlag.count } do
      EvaluateAnomaliesJob.perform_now(batch.id)
    end
  end

  test "flags inventory exhaustion per ingredient" do
    batch = event_batches(:one)
    AnomalyFlag.delete_all
    rule = anomaly_rules(:inventory_exhausted)
    anomaly_rules(:one).update!(enabled: false)

    assert_difference -> { AnomalyFlag.count }, 1 do
      EvaluateAnomaliesJob.perform_now(batch.id)
    end

    flag = AnomalyFlag.last
    assert_equal rule.id, flag.anomaly_rule_id
    assert_equal ingredient_trackers(:one).id, flag.ingredient_tracker_id
    assert_includes flag.message, "Inventory exhausted"
  end
end
