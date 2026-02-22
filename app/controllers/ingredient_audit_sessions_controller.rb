class IngredientAuditSessionsController < ApplicationController
  before_action :authenticate_user!
  before_action :set_store
  before_action -> { require_store_owner!(@store) }
  before_action :set_audit_session, only: %i[show update destroy]

  def index
    sessions = IngredientAuditSession
      .joins(:ingredient_tracker)
      .where(ingredient_trackers: { store_id: @store.id })
      .order(start_date: :desc, id: :desc)

    sessions = sessions.where(ingredient_tracker_id: params[:ingredient_tracker_id]) if params[:ingredient_tracker_id].present?
    sessions = apply_status_filter(sessions)

    paginated, pagination = paginate(sessions)

    render_success(
      { ingredient_audit_sessions: paginated.map { |session| audit_session_payload(session) } },
      status: :ok,
      meta: { pagination: pagination, required_role: "owner", allowed_actions: %w[index create] }
    )
  end

  def create
    tracker = @store.ingredient_trackers.find(audit_session_params[:ingredient_tracker_id])
    audit_session = tracker.ingredient_audit_sessions.new(
      start_date: audit_session_params[:start_date],
      initial_quantity: audit_session_params[:initial_quantity],
      active: true
    )

    if audit_session.save
      render_success(audit_session_payload(audit_session), status: :created, meta: { required_role: "owner", allowed_actions: %w[show update delete] })
    else
      render_error(code: "invalid_ingredient_audit_session", message: "Validation failed", details: audit_session.errors.full_messages, status: :unprocessable_entity)
    end
  end

  def show
    render_success(audit_session_payload(@audit_session), status: :ok, meta: { required_role: "owner", allowed_actions: %w[show update delete] })
  end

  def update
    attributes = {
      active: ActiveModel::Type::Boolean.new.cast(update_params[:active]),
      ended_at: update_params[:ended_at].presence || Time.current
    }

    if @audit_session.update(attributes)
      render_success(audit_session_payload(@audit_session), status: :ok, meta: { required_role: "owner", allowed_actions: %w[show] })
    else
      render_error(code: "invalid_ingredient_audit_session", message: "Validation failed", details: @audit_session.errors.full_messages, status: :unprocessable_entity)
    end
  end

  def destroy
    @audit_session.destroy!
    head :no_content
  end

  private

  def set_store
    @store = Store.find(params[:store_id])
  end

  def set_audit_session
    @audit_session = IngredientAuditSession
      .joins(:ingredient_tracker)
      .where(ingredient_trackers: { store_id: @store.id })
      .find(params[:id])
  end

  def audit_session_params
    params.require(:ingredient_audit_session).permit(:ingredient_tracker_id, :start_date, :initial_quantity)
  end

  def update_params
    params.require(:ingredient_audit_session).permit(:active, :ended_at)
  end

  def audit_session_payload(session)
    {
      id: session.id,
      ingredient_tracker_id: session.ingredient_tracker_id,
      start_date: session.start_date,
      initial_quantity: session.initial_quantity,
      active: session.active,
      ended_at: session.ended_at,
      expected_consumption: session.expected_consumption,
      manual_inflows: session.manual_inflows,
      estimated_remaining: session.estimated_remaining
    }
  end

  def apply_status_filter(scope)
    status = params[:status].to_s.strip.downcase
    return scope if status.blank?

    return scope.where(active: true) if %w[active open true].include?(status)
    return scope.where(active: false) if %w[inactive ended closed false].include?(status)

    scope
  end
end
