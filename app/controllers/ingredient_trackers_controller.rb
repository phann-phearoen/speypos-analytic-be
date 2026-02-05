class IngredientTrackersController < ApplicationController
  before_action :authenticate_user!
  before_action :set_store
  before_action -> { require_store_owner!(@store) }
  before_action :set_tracker, only: :show

  def index
    trackers = @store.ingredient_trackers.order(:name)
    render json: { ingredient_trackers: trackers.map { |t| tracker_payload(t) } }, status: :ok
  end

  def show
    render json: tracker_payload(@tracker), status: :ok
  end

  def create
    tracker = @store.ingredient_trackers.new(tracker_params)

    if tracker.save
      render json: tracker_payload(tracker), status: :created
    else
      render json: { error: "invalid_ingredient_tracker", details: tracker.errors.full_messages }, status: :unprocessable_entity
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
