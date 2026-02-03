# JWT helper encapsulating signing and verification for bearer tokens.
module JsonWebToken
  ALGORITHM = "HS256".freeze

  class << self
    def encode(payload, exp: 1.week.from_now)
      payload = payload.merge(exp: exp.to_i)
      JWT.encode(payload, secret_key, ALGORITHM)
    end

    def decode(token)
      body, = JWT.decode(token, secret_key, true, { algorithm: ALGORITHM })
      body.with_indifferent_access
    rescue JWT::ExpiredSignature
      raise AuthenticationError, "Token has expired"
    rescue JWT::DecodeError => e
      raise AuthenticationError, "Invalid token: #{e.message}"
    end

    private

    def secret_key
      Rails.application.credentials.jwt_secret || raise(AuthenticationError, "JWT secret is not configured")
    end
  end
end
