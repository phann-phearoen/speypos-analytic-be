require "test_helper"

class AnomalyRuleTest < ActiveSupport::TestCase
  fixtures :stores, :anomaly_rules

  test "name unique per store" do
    rule = anomaly_rules(:one)
    dup = AnomalyRule.new(store: rule.store, name: rule.name, rule_type: "yield_deviation", enabled: true)

    refute dup.valid?
    assert_includes dup.errors[:name], "has already been taken"
  end

  test "rule_type must be allowed" do
    rule = AnomalyRule.new(store: stores(:one), name: "Bad", rule_type: "invalid", enabled: true)

    refute rule.valid?
    assert_includes rule.errors[:rule_type], "is not included in the list"
  end

  test "enabled must be boolean" do
    rule = AnomalyRule.new(store: stores(:one), name: "Flag", rule_type: "yield_deviation", enabled: nil)

    refute rule.valid?
    assert_includes rule.errors[:enabled], "is not included in the list"
  end
end
