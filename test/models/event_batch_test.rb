require "test_helper"

class EventBatchTest < ActiveSupport::TestCase
  fixtures :stores

  test "source must be valid" do
    batch = EventBatch.new(store: stores(:one), business_date: Date.today, source: "invalid")

    refute batch.valid?
    assert_includes batch.errors[:source], "is not included in the list"
  end
end
