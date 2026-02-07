class IngredientTrackersController < ApplicationController
  before_action :authenticate_user!
  before_action :set_store
  before_action -> { require_store_owner!(@store) }
  before_action :set_tracker, only: :show

  def index
    trackers = @store.ingredient_trackers.order(:name)
    paginated, pagination = paginate(trackers)

	  render_success({ ingredient_trackers: paginated.map { |t| tracker_payload(t) } }, status: :ok, meta: { pagination: pagination, required_role: "owner", allowed_actions: %w[list create] })
  end

  def show
	  render_success(tracker_payload(@tracker), status: :ok, meta: { required_role: "owner", allowed_actions: %w[show] })
  end

  def create
    tracker = @store.ingredient_trackers.new(tracker_params)

    if tracker.save
	  render_success(tracker_payload(tracker), status: :created, meta: { required_role: "owner", allowed_actions: %w[show] })
    else
	  render_error(code: "invalid_ingredient_tracker", message: "Validation failed", details: tracker.errors.full_messages, status: :unprocessable_entity)
    end
  end

  private

  def set_store
    @store = Store.find(params[:store_id])
  end

  def set_tracker
    @tracker = @store.ingredient_trackers.find(params[:id])
  end

  def tracker_params
    params.require(:ingredient_tracker).permit(:name, :base_unit)
  end

  def tracker_payload(tracker)
    {
      id: tracker.id,
      store_id: tracker.store_id,
      name: tracker.name,
      base_unit: tracker.base_unit
    }
  end
end
