class StoreNotificationSettingsController < ApplicationController
  before_action :authenticate_user!
  before_action :set_store
  before_action -> { require_store_owner!(@store) }

  def show
    setting = ensure_setting
    render_success(setting_payload(setting), status: :ok, meta: { required_role: "owner", allowed_actions: %w[show update] })
  end

  def update
    setting = ensure_setting

    if setting.update(setting_params)
      render_success(setting_payload(setting), status: :ok, meta: { required_role: "owner", allowed_actions: %w[show update] })
    else
      render_error(code: "invalid_notification_setting", message: "Validation failed", details: setting.errors.full_messages, status: :unprocessable_entity)
    end
  end

  private

  def set_store
    @store = Store.find(params[:store_id])
  end

  def ensure_setting
    @store.notification_setting || @store.create_notification_setting!
  end

  def setting_params
    params.require(:notification_setting).permit(:telegram_enabled, :telegram_chat_id)
  end

  def setting_payload(setting)
    {
      id: setting.id,
      store_id: setting.store_id,
      telegram_enabled: setting.telegram_enabled,
      telegram_chat_id: setting.telegram_chat_id,
      last_notified_flag_id: setting.last_notified_flag_id
    }
  end
end
