require "test_helper"

class AnomalyFlagTest < ActiveSupport::TestCase
  fixtures :anomaly_flags

  test "acknowledge sets timestamp and flag" do
    flag = anomaly_flags(:one)
    flag.update!(acknowledged: false, acknowledged_at: nil)

    flag.acknowledge!

    assert flag.acknowledged?
    assert_not_nil flag.acknowledged_at
  end
end
