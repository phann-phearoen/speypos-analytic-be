require "test_helper"

class IngredientAuditSessionsControllerTest < ActionDispatch::IntegrationTest
  fixtures :users, :stores, :store_users, :ingredient_trackers, :ingredient_audit_sessions, :menu_item_projections, :menu_item_tracker_mappings, :events, :event_batches

  def login_user(email:)
    post "/auth/login", params: { email: email, password: "password123" }, as: :json
    assert_response :success
    response.headers["Set-Cookie"].to_s.split(";").first
  end

  test "owner can start audit session" do
    cookie = login_user(email: users(:owner_main).email)
    ingredient_audit_sessions(:active_coffee_audit).update!(active: false, ended_at: Time.current)

    assert_difference -> { IngredientAuditSession.count }, 1 do
      post "/stores/#{stores(:one).id}/ingredient_audit_sessions",
           params: { ingredient_audit_session: { ingredient_tracker_id: ingredient_trackers(:one).id, start_date: Time.current, initial_quantity: 10 } },
           headers: { "HTTP_COOKIE" => cookie },
           as: :json
    end

    assert_response :created
    assert_equal true, response.parsed_body.dig("data", "active")
  end

  test "owner can list ingredient audit sessions with pagination meta" do
    cookie = login_user(email: users(:owner_main).email)

    get "/stores/#{stores(:one).id}/ingredient_audit_sessions", headers: { "HTTP_COOKIE" => cookie }

    assert_response :success
    body = response.parsed_body

    assert_equal "owner", body.dig("meta", "required_role")
    assert_equal %w[index create], body.dig("meta", "allowed_actions")
    assert_equal 2, body.dig("meta", "pagination", "count")
    assert_equal 2, body.dig("meta", "pagination", "total")
    assert_equal 2, body.dig("data", "ingredient_audit_sessions").size
  end

  test "owner can filter ingredient audit sessions by status and ingredient_tracker_id" do
    cookie = login_user(email: users(:owner_main).email)
    tracker = IngredientTracker.create!(store: stores(:one), name: "Milk", base_unit: "L")
    IngredientAuditSession.create!(
      ingredient_tracker: tracker,
      start_date: Time.current,
      initial_quantity: 20,
      active: false,
      ended_at: Time.current
    )

    get "/stores/#{stores(:one).id}/ingredient_audit_sessions",
        params: { status: "inactive", ingredient_tracker_id: tracker.id },
        headers: { "HTTP_COOKIE" => cookie }

    assert_response :success
    sessions = response.parsed_body.dig("data", "ingredient_audit_sessions")

    assert_equal 1, sessions.size
    assert_equal tracker.id, sessions.first["ingredient_tracker_id"]
    assert_equal false, sessions.first["active"]
  end

  test "owner can fetch estimated remaining" do
    cookie = login_user(email: users(:owner_main).email)
    session = ingredient_audit_sessions(:active_coffee_audit)

    get "/stores/#{stores(:one).id}/ingredient_audit_sessions/#{session.id}", headers: { "HTTP_COOKIE" => cookie }

    assert_response :success
    assert response.parsed_body.dig("data", "estimated_remaining").present?
  end

  test "owner can end audit session" do
    cookie = login_user(email: users(:owner_main).email)
    session = ingredient_audit_sessions(:active_coffee_audit)

    patch "/stores/#{stores(:one).id}/ingredient_audit_sessions/#{session.id}",
          params: { ingredient_audit_session: { active: false } },
          headers: { "HTTP_COOKIE" => cookie },
          as: :json

    assert_response :success
    session.reload
    assert_equal false, session.active
    assert session.ended_at.present?
  end

  test "non-owner cannot start audit session" do
    cookie = login_user(email: users(:manager).email)

    post "/stores/#{stores(:two).id}/ingredient_audit_sessions",
         params: { ingredient_audit_session: { ingredient_tracker_id: ingredient_trackers(:two).id, start_date: Time.current, initial_quantity: 10 } },
         headers: { "HTTP_COOKIE" => cookie },
         as: :json

    assert_response :forbidden
  end

  test "non-owner cannot list ingredient audit sessions" do
    cookie = login_user(email: users(:manager).email)

    get "/stores/#{stores(:two).id}/ingredient_audit_sessions", headers: { "HTTP_COOKIE" => cookie }

    assert_response :forbidden
  end
end
