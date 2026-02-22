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
end
