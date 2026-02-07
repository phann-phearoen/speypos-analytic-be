class InventoryYieldConfigsController < ApplicationController
  before_action :authenticate_user!
  before_action :set_store
  before_action -> { require_store_owner!(@store) }
  before_action :set_config, only: :show

  def show
	  render_success(yield_config_payload(@config), status: :ok, meta: { required_role: "owner", allowed_actions: %w[show update] })
  end

  def create
    tracker = @store.ingredient_trackers.find(yield_config_params[:ingredient_tracker_id])
    config = tracker.build_inventory_yield_config(expected_output_per_unit: yield_config_params[:expected_output_per_unit])

    if config.save
	  render_success(yield_config_payload(config), status: :created, meta: { required_role: "owner", allowed_actions: %w[show update] })
    else
	  render_error(code: "invalid_inventory_yield_config", message: "Validation failed", details: config.errors.full_messages, status: :unprocessable_entity)
    end
  end

  def update
    tracker = @store.ingredient_trackers.find(yield_config_params[:ingredient_tracker_id])
    config = tracker.inventory_yield_config || tracker.build_inventory_yield_config

    if config.update(yield_config_params)
	  render_success(yield_config_payload(config), status: :ok, meta: { required_role: "owner", allowed_actions: %w[show update] })
    else
	  render_error(code: "invalid_inventory_yield_config", message: "Validation failed", details: config.errors.full_messages, status: :unprocessable_entity)
    end
  end

  private

  def set_store
    @store = Store.find(params[:store_id])
  end

  def set_config
    tracker = @store.ingredient_trackers.find(params[:id])
    @config = tracker.inventory_yield_config
	  render_error(code: "not_found", message: "Inventory yield config not found", status: :not_found) unless @config
  end

  def yield_config_params
    params.require(:inventory_yield_config).permit(:ingredient_tracker_id, :expected_output_per_unit)
  end

  def yield_config_payload(config)
    {
      id: config.id,
      ingredient_tracker_id: config.ingredient_tracker_id,
      expected_output_per_unit: config.expected_output_per_unit
    }
  end
end
