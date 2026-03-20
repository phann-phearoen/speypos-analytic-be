require "test_helper"

class IngestBurstOptimizationTest < ActionDispatch::IntegrationTest
  include ActiveJob::TestHelper

  fixtures :stores, :store_clients, :event_batches, :events

  setup do
    clear_enqueued_jobs
    clear_performed_jobs
  end

  teardown do
    clear_enqueued_jobs
    clear_performed_jobs
  end

  def with_temporary_cache(cache_store)
    original_cache = Rails.cache
    Rails.cache = cache_store
    yield
  ensure
    Rails.cache = original_cache
  end

  test "burst order ingest enqueues only one summary refresh job" do
    store = stores(:one)
    batch = event_batches(:one)
    headers = { "X-Api-Key" => "main-api-key" }

    with_temporary_cache(ActiveSupport::Cache::MemoryStore.new) do
      assert_enqueued_jobs 1, only: RefreshDailySalesSummaryJob do
        12.times do |i|
          post "/stores/#{store.id}/event_batches/#{batch.id}/events",
               params: {
                 event: {
                   event_type: "ORDER_CREATED",
                   payload: { total: 100 + i },
                   occurred_at: Time.utc(2026, 2, 2, 20, 0, i)
                 }
               },
               headers: headers,
               as: :json

          assert_response :created
        end
      end

      job = enqueued_jobs.find { |entry| entry[:job] == RefreshDailySalesSummaryJob }
      assert_equal "reports", job[:queue]
      assert_equal store.id, job[:args][0]
      assert_equal "2026-02-02T20:00:00Z", job[:args][1]
    end
  end

  test "burst order ingest eventually updates daily summary once jobs run" do
    store = stores(:one)
    batch = event_batches(:one)
    headers = { "X-Api-Key" => "main-api-key" }

    with_temporary_cache(ActiveSupport::Cache::MemoryStore.new) do
      [120, 80, 50].each_with_index do |total, i|
        post "/stores/#{store.id}/event_batches/#{batch.id}/events",
             params: {
               event: {
                 event_type: "ORDER_CREATED",
                 payload: { total: total },
                 occurred_at: Time.utc(2026, 2, 2, 21, 0, i)
               }
             },
             headers: headers,
             as: :json

        assert_response :created
      end

      job = enqueued_jobs.find { |entry| entry[:job] == RefreshDailySalesSummaryJob }
      assert_not_nil job
      RefreshDailySalesSummaryJob.perform_now(*job[:args])
    end

    summary = DailySalesSummary.find_by(store: store, business_date: Date.new(2026, 2, 2))
    assert_not_nil summary
    assert_equal BigDecimal("5260"), summary.total_sales_amount
    assert_equal 5, summary.total_orders_count
    assert_equal 2, summary.total_items_sold
  end
end
