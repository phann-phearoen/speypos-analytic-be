require "test_helper"

class InventoryMovementsControllerTest < ActionDispatch::IntegrationTest
  fixtures :users, :stores, :store_users, :ingredient_trackers, :ingredient_audit_sessions

  def login_user(email:)
    post "/auth/login", params: { email: email, password: "password123" }, as: :json
    assert_response :success
    response.headers["Set-Cookie"].to_s.split(";").first
  end

  test "owner can add inflow to active audit session" do
    cookie = login_user(email: users(:owner_main).email)
    session = ingredient_audit_sessions(:active_coffee_audit)

    assert_difference -> { InventoryMovement.count }, 1 do
      post "/stores/#{stores(:one).id}/inventory_movements",
           params: {
             inventory_movement: {
               ingredient_tracker_id: session.ingredient_tracker_id,
               audit_session_id: session.id,
               movement_type: "inflow",
               quantity: 3,
               occurred_at: Time.current,
               source: "manual"
             }
           },
           headers: { "HTTP_COOKIE" => cookie },
           as: :json
    end

    assert_response :created
    assert_equal session.id, response.parsed_body.dig("data", "audit_session_id")
  end
end
