require "test_helper"

class EvaluateAnomaliesJobTest < ActiveJob::TestCase
  fixtures :event_batches, :anomaly_rules, :stores

  test "creates flags for enabled rules" do
    batch = event_batches(:one)
    AnomalyFlag.delete_all

    assert_difference -> { AnomalyFlag.count }, 1 do
      EvaluateAnomaliesJob.perform_now(batch.id)
    end

    flag = AnomalyFlag.last
    assert_equal batch.store_id, flag.store_id
    assert_equal anomaly_rules(:one).id, flag.anomaly_rule_id
    assert_equal batch.id, flag.event_batch_id
  end
end
