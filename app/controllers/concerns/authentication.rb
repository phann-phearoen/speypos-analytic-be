module Authentication
  extend ActiveSupport::Concern

  included do
    attr_reader :current_user, :current_store_client

    rescue_from AuthenticationError, with: :render_unauthorized
    rescue_from AuthorizationError, with: :render_forbidden
  end

  def authenticate_user!
    token = cookie_token || bearer_token
    raise AuthenticationError, "Missing token" if token.blank?

    claims = JsonWebToken.decode(token)
    @current_user = User.find_by(id: claims[:sub])
    raise AuthenticationError, "User not found" unless @current_user

    set_actor_env(type: "user", id: @current_user.id)
  end

  def authenticate_store_client!(store_id: params[:store_id])
    api_key = api_key_header
    raise AuthenticationError, "Missing API key" if api_key.blank?
    raise AuthenticationError, "Missing store scope" if store_id.blank?

    client = StoreClient.find_by(store_id: store_id, api_key_digest: StoreClient.digest(api_key))
    raise AuthenticationError, "Invalid API key" unless client
    raise AuthenticationError, "Client revoked" if client.revoked_at.present?

    @current_store_client = client
    client.touch(:last_seen_at)

    set_actor_env(type: "store_client", id: client.id)
  end

  def authenticate_ingest_actor!(store)
    if api_key_header.present?
      authenticate_store_client!(store_id: store.id)
    else
      authenticate_user!
      require_store_member!(store)
    end
  end

  # Authenticate a store client using only the API key (no store scope).
  # Useful for POS handshake when the client does not yet know its store_id.
  def authenticate_store_client_by_key!(touch_last_seen: true)
    api_key = api_key_header
    raise AuthenticationError, "Missing API key" if api_key.blank?

    client = StoreClient.find_by(api_key_digest: StoreClient.digest(api_key))
    raise AuthenticationError, "Invalid API key" unless client
    raise AuthenticationError, "Client revoked" if client.revoked_at.present?

    @current_store_client = client
    client.touch(:last_seen_at) if touch_last_seen

    set_actor_env(type: "store_client", id: client.id)
    client
  end

  private

  def bearer_token
    header = request.headers["Authorization"].to_s
    scheme, token = header.split(" ", 2)
    return token if scheme&.casecmp("Bearer")&.zero?

    nil
  end

  def cookie_token
    cookies.encrypted[:auth_token]
  end

  def api_key_header
    request.headers["X-Api-Key"].presence
  end

  def set_auth_cookie!(token, expires: 1.week.from_now)
    cookies.encrypted[:auth_token] = {
      value: token,
      httponly: true,
      secure: Rails.env.production?,
      same_site: :lax,
      expires: expires,
      path: "/"
    }
  end

  def clear_auth_cookie!
    cookies.delete(:auth_token, path: "/")
  end

  def render_unauthorized(error)
	render_error(code: "unauthorized", message: error.message, status: :unauthorized)
  end

  def render_forbidden(error)
	render_error(code: "forbidden", message: error.message, status: :forbidden)
  end

  def set_actor_env(type:, id:)
    request.env["current_actor_type"] = type
    request.env["current_actor_id"] = id
  end
end
