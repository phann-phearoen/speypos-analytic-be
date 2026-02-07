class StoreClientsController < ApplicationController
  before_action :authenticate_user!
  before_action :set_store

  def index
    require_store_owner!(@store)
	  render_success({ store_clients: @store.store_clients.map { |client| store_client_payload(client) } }, status: :ok)
  end

  def show
    require_store_owner!(@store)
	  render_success(store_client_payload(store_client), status: :ok)
  end

  def create
    require_store_owner!(@store)

    client = @store.store_clients.new(store_client_params)

    if client.save
	  render_success(store_client_payload(client, include_api_key: true), status: :created)
    else
	  render_error(code: "invalid_store_client", message: "Validation failed", details: client.errors.full_messages, status: :unprocessable_entity)
    end
  end

  def rotate
    require_store_owner!(@store)

    client = store_client
    client.rotate_api_key!

	  render_success(store_client_payload(client, include_api_key: true), status: :ok)
  end

  private

  def set_store
    @store = Store.find(params[:store_id])
  end

  def store_client
    @store.store_clients.find(params[:id])
  end

  def store_client_params
    params.require(:store_client).permit(:name)
  end

  def store_client_payload(client, include_api_key: false)
    payload = {
      id: client.id,
      store_id: client.store_id,
      name: client.name,
      revoked_at: client.revoked_at,
      last_seen_at: client.last_seen_at
    }

    payload[:api_key] = client.plaintext_api_key if include_api_key
    payload
  end
end
