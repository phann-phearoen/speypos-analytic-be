class StoreSettingsController < ApplicationController
  before_action :authenticate_user!
  before_action :set_store
  before_action -> { require_store_owner!(@store) }

  def show
    setting = ensure_setting
    render_success(setting_payload(setting), status: :ok, meta: { required_role: "owner", allowed_actions: %w[show update] })
  end

  def update
    setting = ensure_setting
    setting.apply_patch(settings_params)

    if setting.save
      render_success(setting_payload(setting), status: :ok, meta: { required_role: "owner", allowed_actions: %w[show update] })
    else
      render_error(code: "invalid_store_setting", message: "Validation failed", details: setting.errors.full_messages, status: :unprocessable_entity)
    end
  end

  private

  def set_store
    @store = Store.find(params[:store_id])
  end

  def ensure_setting
    @store.setting || @store.create_setting!
  end

  def settings_params
    params.require(:settings).to_unsafe_h
  end

  def setting_payload(setting)
    {
      id: setting.id,
      store_id: setting.store_id,
      settings: setting.normalized_settings
    }
  end
end
