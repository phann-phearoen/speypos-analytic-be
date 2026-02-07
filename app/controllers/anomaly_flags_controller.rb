class AnomalyFlagsController < ApplicationController
  before_action :authenticate_user!
  before_action :set_store
  before_action -> { require_store_owner!(@store) }

  def index
    flags = @store.anomaly_flags.includes(:anomaly_rule, :event_batch).order(triggered_at: :desc, created_at: :desc)
    render json: { anomaly_flags: flags.map { |flag| flag_payload(flag) } }, status: :ok
  end

  private

  def set_store
    @store = Store.find(params[:store_id])
  end

  def flag_payload(flag)
    {
      id: flag.id,
      store_id: flag.store_id,
      anomaly_rule_id: flag.anomaly_rule_id,
      event_batch_id: flag.event_batch_id,
      message: flag.message,
      triggered_at: flag.triggered_at
    }
  end
end
