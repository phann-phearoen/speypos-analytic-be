module Authentication
  extend ActiveSupport::Concern

  included do
    attr_reader :current_user

    rescue_from AuthenticationError, with: :render_unauthorized
    rescue_from AuthorizationError, with: :render_forbidden
  end

  def authenticate_user!
    token = cookie_token || bearer_token
    raise AuthenticationError, "Missing token" if token.blank?

    claims = JsonWebToken.decode(token)
    @current_user = User.find_by(id: claims[:sub])
    raise AuthenticationError, "User not found" unless @current_user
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
    render json: { error: "unauthorized", message: error.message }, status: :unauthorized
  end

  def render_forbidden(error)
    render json: { error: "forbidden", message: error.message }, status: :forbidden
  end
end
