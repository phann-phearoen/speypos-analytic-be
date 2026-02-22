class InventoryMovementsController < ApplicationController
  before_action :authenticate_user!
  before_action :set_store
  before_action -> { require_store_owner!(@store) }
  before_action :set_movement, only: :show

  def index
    movements = @store.inventory_movements.includes(:ingredient_tracker).order(occurred_at: :desc, id: :desc)
    movements = movements.where(ingredient_tracker_id: params[:ingredient_tracker_id]) if params[:ingredient_tracker_id].present?

    paginated, pagination = paginate(movements)

    render_success(
      { inventory_movements: paginated.map { |movement| movement_payload(movement) } },
      status: :ok,
      meta: { pagination: pagination, required_role: "owner", allowed_actions: %w[list create show] }
    )
  end

  def show
    render_success(
      movement_payload(@movement),
      status: :ok,
      meta: { required_role: "owner", allowed_actions: %w[show] }
    )
  end

  def create
    movement = @store.inventory_movements.new(movement_params)

    if movement.save
      render_success(
        movement_payload(movement),
        status: :created,
        meta: { required_role: "owner", allowed_actions: %w[show] }
      )
    else
      render_error(
        code: "invalid_inventory_movement",
        message: "Validation failed",
        details: movement.errors.full_messages,
        status: :unprocessable_entity
      )
    end
  end

  private

  def set_store
    @store = Store.find(params[:store_id])
  end

  def set_movement
    @movement = @store.inventory_movements.find(params[:id])
  end

  def movement_params
    params.require(:inventory_movement).permit(:ingredient_tracker_id, :audit_session_id, :movement_type, :quantity, :occurred_at, :source)
  end

  def movement_payload(movement)
    {
      id: movement.id,
      store_id: movement.store_id,
      ingredient_tracker_id: movement.ingredient_tracker_id,
      audit_session_id: movement.audit_session_id,
      movement_type: movement.movement_type,
      quantity: movement.quantity,
      occurred_at: movement.occurred_at,
      source: movement.source
    }
  end
end
