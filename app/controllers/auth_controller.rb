class AuthController < ApplicationController
  before_action :authenticate_user!, only: :me

  def register
    user = User.new(user_params)

    if user.save
      issue_session_for(user)
      render json: { user: user_payload(user) }, status: :created
    else
      render json: { error: "invalid_user", details: user.errors.full_messages }, status: :unprocessable_entity
    end
  end

  def login
    user = User.find_by("LOWER(email) = ?", params[:email].to_s.downcase)

    unless user&.authenticate(params[:password].to_s)
      return render json: { error: "invalid_credentials" }, status: :unauthorized
    end

    issue_session_for(user)
    render json: { user: user_payload(user) }, status: :ok
  end

  def me
    render json: { user: user_payload(current_user) }
  end

  def logout
    clear_auth_cookie!
    head :no_content
  end

  private

  def user_params
    params.require(:user).permit(:email, :password, :password_confirmation)
  end

  def issue_session_for(user)
    token = JsonWebToken.encode({ sub: user.id }, exp: 1.week.from_now)
    set_auth_cookie!(token, expires: 1.week.from_now)
  end

  def user_payload(user)
    { id: user.id, email: user.email }
  end
end
