class MenuItemProjectionsController < ApplicationController
  before_action :authenticate_user!
  before_action :set_store
  before_action -> { require_store_owner!(@store) }
  before_action :set_projection, only: :show

  def index
    projections = @store.menu_item_projections.order(:display_name)
	  render_success({ menu_item_projections: projections.map { |p| projection_payload(p) } }, status: :ok)
  end

  def show
	  render_success(projection_payload(@projection), status: :ok)
  end

  def create
    projection = @store.menu_item_projections.new(projection_params)

    if projection.save
	  render_success(projection_payload(projection), status: :created)
    else
	  render_error(code: "invalid_menu_item_projection", message: "Validation failed", details: projection.errors.full_messages, status: :unprocessable_entity)
    end
  end

  private

  def set_store
    @store = Store.find(params[:store_id])
  end

  def set_projection
    @projection = @store.menu_item_projections.find(params[:id])
  end

  def projection_params
    params.require(:menu_item_projection).permit(:external_menu_item_id, :display_name)
  end

  def projection_payload(projection)
    {
      id: projection.id,
      store_id: projection.store_id,
      external_menu_item_id: projection.external_menu_item_id,
      display_name: projection.display_name
    }
  end
end
