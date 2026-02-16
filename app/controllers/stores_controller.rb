class StoresController < ApplicationController
  before_action :authenticate_user!
  before_action :set_store, only: %i[show update]

  def create
    store = nil

    Store.transaction do
      store = Store.new(store_params)
      store.owner_user = current_user
      store.save!
    end

    render_success(store_payload(store), status: :created, meta: { required_role: "user", allowed_actions: %w[create show] })
  rescue ActiveRecord::RecordInvalid => e
    render_error(code: "invalid_store", message: "Validation failed", details: store&.errors&.full_messages || [e.message], status: :unprocessable_entity)
  end

  def show
    require_store_member!(@store)
    render_success(store_payload(@store), status: :ok, meta: { required_role: "member", allowed_actions: %w[show] })
  end

  def update
    require_store_owner!(@store)

    if @store.update(store_params)
      render_success(store_payload(@store), status: :ok, meta: { required_role: "owner", allowed_actions: %w[show update] })
    else
	    render_error(code: "invalid_store", message: "Validation failed", details: @store.errors.full_messages, status: :unprocessable_entity)
    end
  end

  private

  def set_store
    @store = Store.find(params[:id])
  end

  def store_params
    params.require(:store).permit(:name, :timezone)
  end

  def store_payload(store)
    {
      id: store.id,
      name: store.name,
      timezone: store.timezone,
      owner_user_id: store.owner_user_id
    }
  end
end
