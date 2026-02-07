require "test_helper"

class EventsControllerTest < ActionDispatch::IntegrationTest
  fixtures :users, :stores, :store_users, :store_clients, :event_batches, :events

  def login_user(email:, password: "password123")
    post "/auth/login", params: { email: email, password: password }, as: :json
    assert_response :success
    response.headers["Set-Cookie"].to_s.split(";").first
  end

  test "store client can append event to batch in same store" do
    client = store_clients(:main_client)
    batch = event_batches(:one)

    assert_difference -> { Event.count }, 1 do
      post "/stores/#{client.store_id}/event_batches/#{batch.id}/events", params: { event: { event_type: "ORDER_CREATED", payload: { total: 10 }, occurred_at: Time.current } }, headers: { "X-Api-Key" => "main-api-key" }, as: :json
    end

    assert_response :created
	  assert_equal batch.id, response.parsed_body.dig("data", "event_batch_id")
  end

  test "api key cannot append to batch in another store" do
    client = store_clients(:main_client)
    batch = event_batches(:two)

    assert_no_difference -> { Event.count } do
      post "/stores/#{stores(:two).id}/event_batches/#{batch.id}/events", params: { event: { event_type: "ORDER_CREATED", payload: { total: 10 }, occurred_at: Time.current } }, headers: { "X-Api-Key" => "main-api-key" }, as: :json
    end

    assert_response :unauthorized
  end

  test "rejects bad payload shape" do
    client = store_clients(:main_client)
    batch = event_batches(:one)

    assert_no_difference -> { Event.count } do
      post "/stores/#{client.store_id}/event_batches/#{batch.id}/events", params: { event: { event_type: "ORDER_CREATED", payload: { total: "abc" }, occurred_at: Time.current } }, headers: { "X-Api-Key" => "main-api-key" }, as: :json
    end

    assert_response :unprocessable_entity
	  assert_includes Array(response.parsed_body.dig("errors", 0, "details")).join, "total must be a number"
  end

  test "store member can append event" do
    cookie = login_user(email: users(:manager).email)
    batch = event_batches(:two)

    assert_difference -> { Event.count }, 1 do
      post "/stores/#{stores(:two).id}/event_batches/#{batch.id}/events", params: { event: { event_type: "INVENTORY_ADDED", payload: { quantity: 1, ingredient_tracker_id: ingredient_trackers(:two).id }, occurred_at: Time.current } }, headers: { "HTTP_COOKIE" => cookie }, as: :json
    end

    assert_response :created
  end

  test "store membership enforced for jwt" do
    cookie = login_user(email: users(:owner_main).email)
    batch = event_batches(:two)

    post "/stores/#{stores(:two).id}/event_batches/#{batch.id}/events", params: { event: { event_type: "ORDER_CREATED", payload: { total: 5 }, occurred_at: Time.current } }, headers: { "HTTP_COOKIE" => cookie }, as: :json

    assert_response :forbidden
  end

  test "ingest notifications include actor and store context" do
    client = store_clients(:main_client)
    batch = event_batches(:one)
    events = []

    subscriber = ActiveSupport::Notifications.subscribe("ingest.event") do |_name, _started, _finished, _id, payload|
      events << payload
    end

    begin
      post "/stores/#{client.store_id}/event_batches/#{batch.id}/events", params: { event: { event_type: "ORDER_CREATED", payload: { total: 10 }, occurred_at: Time.current } }, headers: { "X-Api-Key" => "main-api-key" }, as: :json

      assert_response :created
    ensure
      ActiveSupport::Notifications.unsubscribe(subscriber)
    end

    payload = events.last
    assert_equal client.store_id, payload[:store_id]
    assert_equal "store_client", payload[:actor_type]
    assert payload[:request_id].present?
    assert_equal true, payload[:success]
  end
end
