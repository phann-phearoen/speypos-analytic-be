require "test_helper"
require "csv"

# Integration tests driven by real anonymised production data from
# test/fixtures/curated-pack-anon/.  Each test creates fresh store/client
# records so it never conflicts with existing fixtures.
#
# Batch map (from manifest.csv):
#   14 → Store 1, 2026-02-28,  20 ORDER_CREATED (partial day in pack)
#   29 → Store 2, 2026-03-05, 200 ORDER_CREATED (crosses PP midnight → TZ split)
#   34 → Store 2, 2026-03-08, 151 ORDER_CREATED (full day in pack)
#   52 → Store 1, 2026-03-14,  49 ORDER_CREATED (full day in pack)
#   62 → Store 1, 2026-03-19,  43 ORDER_CREATED (partial day in pack)
class CuratedWorkflowTest < ActionDispatch::IntegrationTest
  include ActiveJob::TestHelper

  PACK_PATH = Rails.root.join("test/fixtures/curated-pack-anon").freeze

  # ── pack data loaders ────────────────────────────────────────────────────

  def pack_stores
    @pack_stores ||= CSV.foreach(PACK_PATH.join("stores.csv"), headers: true).map(&:to_h)
  end

  def pack_events
    @pack_events ||= JSON.parse(PACK_PATH.join("events.json").read)
  end

  # Filters by the PRODUCTION event_batch_id (integer in events.json).
  def pack_events_for(batch_production_id)
    pack_events.select { |e| e["event_batch_id"] == batch_production_id }
  end

  def pack_expected(store_production_id:, business_date:)
    @summaries ||= CSV.foreach(
      PACK_PATH.join("expected_daily_sales_summaries.csv"), headers: true
    ).map(&:to_h)
    @summaries.find do |s|
      s["store_id"] == store_production_id.to_s &&
        s["business_date"] == business_date.to_s
    end
  end

  # ── store / client factory ───────────────────────────────────────────────

  # Creates a fresh Store + StoreClient in the test DB that mirrors a
  # production store row from stores.csv.  Returns [store, raw_api_key].
  def create_curated_store(production_store_id)
    row = pack_stores.find { |s| s["id"] == production_store_id.to_s }
    store = Store.create!(
      name: "#{row['name']} (test #{SecureRandom.hex(2)})",
      timezone: row["timezone"],
      owner_user: users(:owner_main)
    )
    api_key_raw = "curated-#{production_store_id}-#{SecureRandom.hex(8)}"
    store.store_clients.create!(
      name: "Curated Test Client",
      api_key_digest: Digest::SHA256.hexdigest(api_key_raw)
    )
    [store, api_key_raw]
  end

  # ── event insertion helpers ──────────────────────────────────────────────

  def coerce_payload(raw)
    raw.is_a?(String) ? JSON.parse(raw) : raw
  end

  # Inserts events directly via ActiveRecord (bypasses HTTP) for correctness
  # tests.  We let the after_create_commit callback fire — it will enqueue
  # jobs into the test queue, but those are ignored; we call the upserter
  # service directly afterwards so the test is focused on aggregation logic.
  def insert_events_directly(store, batch, events_data)
    events_data.each do |ev|
        # Append " UTC" so Time.parse treats the timestamp as UTC regardless of
        # the system's local timezone (production SQLite stores UTC without suffix).
        Event.create!(
          store: store,
          event_batch: batch,
          event_type: ev["event_type"],
          occurred_at: Time.parse(ev["occurred_at"] + " UTC"),
          payload: coerce_payload(ev["payload"])
        )
    end
  end

  # Temporarily replaces the Rails cache with a fresh MemoryStore so that
  # the atomic unless_exist: true dedup key works correctly in tests
  # (the test env default is :null_store which always returns true for writes).
  def with_temporary_cache
    original = Rails.cache
    Rails.cache = ActiveSupport::Cache::MemoryStore.new
    yield
  ensure
    Rails.cache = original
  end

  # Posts an event_batch via the HTTP API and returns the parsed response body.
  def post_event_batch(store, business_date, api_key)
    post "/stores/#{store.id}/event_batches",
         params: { event_batch: { business_date: business_date, source: "shift_close" } },
         headers: { "X-Api-Key" => api_key },
         as: :json
    assert_response :created
    response.parsed_body["data"]
  end

  # ── shared setup / teardown ──────────────────────────────────────────────

  setup { clear_enqueued_jobs }
  teardown { clear_enqueued_jobs }

  # ── TEST 1 ───────────────────────────────────────────────────────────────
  # Batch 34 — Store 2, 2026-03-08 (151 events = full day in pack)
  # All 151 ORDER_CREATED events fall on 2026-03-08 Asia/Phnom_Penh, so the
  # upserter aggregating that date must match the production summary exactly.
  test "batch 34: aggregation of 151 real events matches production summary (store 2, large burst)" do
    store, = create_curated_store(2)
    batch  = store.event_batches.create!(business_date: "2026-03-08", source: "shift_close")
    events = pack_events_for(34)

    assert_equal 151, events.size, "Expected 151 events for batch 34 in the pack"

    insert_events_directly(store, batch, events)

    occurred_at = Time.parse(events.first["occurred_at"] + " UTC")
    Reports::DailySalesSummaryUpserter.new(store: store, occurred_at: occurred_at).call

    exp = pack_expected(store_production_id: 2, business_date: "2026-03-08")
    s   = DailySalesSummary.find_by!(store: store, business_date: Date.new(2026, 3, 8))

    assert_equal BigDecimal(exp["total_sales_amount"]), s.total_sales_amount,
      "total_sales_amount mismatch for batch 34"
    assert_equal exp["total_orders_count"].to_i, s.total_orders_count,
      "total_orders_count mismatch for batch 34"
    assert_equal exp["total_items_sold"].to_i, s.total_items_sold,
      "total_items_sold mismatch for batch 34"
  end

  # ── TEST 2 ───────────────────────────────────────────────────────────────
  # Batch 52 — Store 1, 2026-03-14 (49 events = full day in pack)
  # Smaller burst; every event's occurred_at falls on 2026-03-14 PP.
  test "batch 52: aggregation of 49 real events matches production summary (store 1, small burst)" do
    store, = create_curated_store(1)
    batch  = store.event_batches.create!(business_date: "2026-03-14", source: "shift_close")
    events = pack_events_for(52)

    assert_equal 49, events.size, "Expected 49 events for batch 52 in the pack"

    insert_events_directly(store, batch, events)

    occurred_at = Time.parse(events.first["occurred_at"] + " UTC")
    Reports::DailySalesSummaryUpserter.new(store: store, occurred_at: occurred_at).call

    exp = pack_expected(store_production_id: 1, business_date: "2026-03-14")
    s   = DailySalesSummary.find_by!(store: store, business_date: Date.new(2026, 3, 14))

    assert_equal BigDecimal(exp["total_sales_amount"]), s.total_sales_amount,
      "total_sales_amount mismatch for batch 52"
    assert_equal exp["total_orders_count"].to_i, s.total_orders_count,
      "total_orders_count mismatch for batch 52"
    assert_equal exp["total_items_sold"].to_i, s.total_items_sold,
      "total_items_sold mismatch for batch 52"
  end

  # ── TEST 3 ───────────────────────────────────────────────────────────────
  # Batch 29 — Store 2, 2026-03-05  (200 events crossing PP midnight)
  #
  # Store 2 timezone: Asia/Phnom_Penh (UTC+7).
  # The batch spans 2026-03-04 23:29 UTC → 2026-03-06 10:48 UTC.
  # In Phnom Penh:
  #   2026-03-05 00:00 PP = 2026-03-04 17:00 UTC  (window start)
  #   2026-03-06 00:00 PP = 2026-03-05 17:00 UTC  (window end, exclusive)
  #
  # Events within that UTC window belong to business_date 2026-03-05 PP.
  # The production summary confirms 114 orders / 795000 total for that date.
  # The remaining 86 events belong to 2026-03-06 PP and must NOT be counted.
  test "batch 29: timezone boundary correctly counts only 2026-03-05 PP events out of 200" do
    store, = create_curated_store(2)
    batch  = store.event_batches.create!(business_date: "2026-03-05", source: "shift_close")
    events = pack_events_for(29)

    assert_equal 200, events.size, "Expected 200 events for batch 29 in the pack"

    insert_events_directly(store, batch, events)

    # Use the chronologically first event (2026-03-04 23:29 UTC = 2026-03-05 06:29 PP)
    # to anchor the upserter to business_date 2026-03-05 PP.
    earliest_occurred_at = Time.parse(
      events.min_by { |e| e["occurred_at"] }["occurred_at"] + " UTC"
    )
    Reports::DailySalesSummaryUpserter.new(store: store, occurred_at: earliest_occurred_at).call

    exp = pack_expected(store_production_id: 2, business_date: "2026-03-05")
    s   = DailySalesSummary.find_by!(store: store, business_date: Date.new(2026, 3, 5))

    assert_equal BigDecimal(exp["total_sales_amount"]), s.total_sales_amount,
      "Timezone split incorrect: total_sales_amount for 2026-03-05 PP should exclude March 6 events"
    assert_equal exp["total_orders_count"].to_i, s.total_orders_count,
      "Timezone split incorrect: only #{exp['total_orders_count']} of 200 events belong to 2026-03-05 PP"
    assert_equal exp["total_items_sold"].to_i, s.total_items_sold,
      "Timezone split incorrect: total_items_sold for 2026-03-05 PP"
  end

  # ── TEST 4 ───────────────────────────────────────────────────────────────
  # Batch 52 via HTTP API (49 real POSTs, simulating a shift close burst)
  #
  # Posting all 49 events end-to-end through the HTTP stack must result in
  # exactly ONE RefreshDailySalesSummaryJob enqueued, proving the atomic
  # unless_exist: true dedup gate holds under a real-data burst.
  test "batch 52: 49 http-posted real events enqueue exactly one refresh job (dedup gate)" do
    store, api_key = create_curated_store(1)
    events = pack_events_for(52)

    with_temporary_cache do
      assert_enqueued_jobs 1, only: RefreshDailySalesSummaryJob do
        batch_data = post_event_batch(store, "2026-03-14", api_key)

        events.each do |ev|
          post "/stores/#{store.id}/event_batches/#{batch_data['id']}/events",
               params: {
                 event: {
                   event_type: ev["event_type"],
                   occurred_at: ev["occurred_at"],
                   payload: coerce_payload(ev["payload"])
                 }
               },
               headers: { "X-Api-Key" => api_key },
               as: :json
          assert_response :created
        end
      end

      job = enqueued_jobs.find { |j| j[:job] == RefreshDailySalesSummaryJob }
      assert_not_nil job, "Expected a RefreshDailySalesSummaryJob to be enqueued"
      assert_equal "reports", job[:queue],
        "Refresh job must be enqueued on the throttled :reports queue"
      assert_equal store.id, job[:args][0],
        "Job must carry the test store's id, not a production id"
    end
  end
end
