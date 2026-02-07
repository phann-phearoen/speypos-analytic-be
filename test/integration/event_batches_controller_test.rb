require "test_helper"

class EventBatchesControllerTest < ActionDispatch::IntegrationTest
  fixtures :users, :stores, :store_users, :store_clients, :event_batches

  def login_user(email:, password: "password123")
    post "/auth/login", params: { email: email, password: password }, as: :json
    assert_response :success
    response.headers["Set-Cookie"].to_s.split(";").first
  end

  test "store client can create event batch via api key" do
    client = store_clients(:main_client)

    assert_enqueued_with(job: EvaluateAnomaliesJob) do
      assert_difference -> { EventBatch.count }, 1 do
        post "/stores/#{client.store_id}/event_batches", params: { event_batch: { business_date: Date.today, source: "manual" } }, headers: { "X-Api-Key" => "main-api-key" }, as: :json
      end
    end

    assert_response :created
	  payload = response.parsed_body["data"]
	  assert_equal client.store_id, payload["store_id"]
  end

  test "api key cannot create batch for another store" do
    client = store_clients(:main_client)

    assert_no_difference -> { EventBatch.count } do
      post "/stores/#{stores(:two).id}/event_batches", params: { event_batch: { business_date: Date.today, source: "manual" } }, headers: { "X-Api-Key" => "main-api-key" }, as: :json
    end

    assert_response :unauthorized
  end

  test "store member with jwt can create and list batches" do
    cookie = login_user(email: users(:manager).email)

    assert_difference -> { EventBatch.count }, 1 do
      post "/stores/#{stores(:two).id}/event_batches", params: { event_batch: { business_date: Date.today, source: "manual" } }, headers: { "HTTP_COOKIE" => cookie }, as: :json
    end

    assert_response :created

    get "/stores/#{stores(:two).id}/event_batches", headers: { "HTTP_COOKIE" => cookie }
    assert_response :success
	  assert response.parsed_body.dig("data", "event_batches").present?
  end

  test "store membership required when using jwt" do
    cookie = login_user(email: users(:owner_main).email)

    post "/stores/#{stores(:two).id}/event_batches", params: { event_batch: { business_date: Date.today, source: "manual" } }, headers: { "HTTP_COOKIE" => cookie }, as: :json

    assert_response :forbidden
  end

  test "correlation id is echoed" do
    client = store_clients(:main_client)
    correlation_id = "test-correlation-id"

    post "/stores/#{client.store_id}/event_batches", params: { event_batch: { business_date: Date.today, source: "manual" } }, headers: { "X-Api-Key" => "main-api-key", "X-Correlation-Id" => correlation_id }, as: :json

    assert_response :created
    assert_equal correlation_id, response.headers["X-Correlation-Id"]
  end
end
