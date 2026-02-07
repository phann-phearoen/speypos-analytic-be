class MenuItemTrackerMappingsController < ApplicationController
  before_action :authenticate_user!
  before_action :set_store
  before_action -> { require_store_owner!(@store) }
  before_action :set_mapping, only: :show

  def index
    mappings = @store.menu_item_tracker_mappings.includes(:menu_item_projection, :ingredient_tracker).order(:id)
	  render_success({ menu_item_tracker_mappings: mappings.map { |m| mapping_payload(m) } }, status: :ok)
  end

  def show
	  render_success(mapping_payload(@mapping), status: :ok)
  end

  def create
    projection = @store.menu_item_projections.find(mapping_params[:menu_item_projection_id])
    tracker = @store.ingredient_trackers.find(mapping_params[:ingredient_tracker_id])

    mapping = MenuItemTrackerMapping.new(menu_item_projection: projection, ingredient_tracker: tracker, quantity: mapping_params[:quantity])

    if mapping.save
	  render_success(mapping_payload(mapping), status: :created)
    else
	  render_error(code: "invalid_menu_item_tracker_mapping", message: "Validation failed", details: mapping.errors.full_messages, status: :unprocessable_entity)
    end
  end

  private

  def set_store
    @store = Store.find(params[:store_id])
  end

  def set_mapping
    @mapping = @store.menu_item_tracker_mappings.find(params[:id])
  end

  def mapping_params
    params.require(:menu_item_tracker_mapping).permit(:menu_item_projection_id, :ingredient_tracker_id, :quantity)
  end

  def mapping_payload(mapping)
    {
      id: mapping.id,
      menu_item_projection_id: mapping.menu_item_projection_id,
      ingredient_tracker_id: mapping.ingredient_tracker_id,
      quantity: mapping.quantity
    }
  end
end
