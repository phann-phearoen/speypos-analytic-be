class StoreUsersController < ApplicationController
  before_action :authenticate_user!
  before_action :set_store

  def index
    require_store_owner!(@store)

    paginated, pagination = paginate(@store.store_users.includes(:user).order(:id))

	  render_success({ store_users: paginated.map { |membership| store_user_payload(membership) } }, status: :ok, meta: { pagination: pagination, required_role: "owner", allowed_actions: %w[list create] })
  end

  def create
    require_store_owner!(@store)

    role = store_user_params[:role].presence || "manager"
    if role == "owner"
	  return render_error(code: "invalid_role", message: "Owner role is set during store creation only", status: :unprocessable_entity)
    end

    membership = @store.store_users.new(user_id: store_user_params[:user_id], role: role)

    if membership.save
      render_success(store_user_payload(membership), status: :created, meta: { required_role: "owner", allowed_actions: %w[create] })
    else
	  render_error(code: "invalid_store_user", message: "Validation failed", details: membership.errors.full_messages, status: :unprocessable_entity)
    end
  end

  private

  def set_store
    @store = Store.find(params[:store_id])
  end

  def store_user_params
    params.require(:store_user).permit(:user_id, :role)
  end

  def store_user_payload(membership)
    {
      id: membership.id,
      store_id: membership.store_id,
      user_id: membership.user_id,
      role: membership.role,
      user_email: membership.user&.email
    }
  end
end
