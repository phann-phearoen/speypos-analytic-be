class AnomalyFlagsController < ApplicationController
  before_action :authenticate_user!
  before_action :set_store
  before_action -> { require_store_owner!(@store) }
  before_action :set_flag, only: :update

  def index
    flags = @store.anomaly_flags.includes(:anomaly_rule, :event_batch)
    flags = flags.where(anomaly_rule_id: params[:anomaly_rule_id]) if params[:anomaly_rule_id].present?
    flags = flags.where(event_batch_id: params[:event_batch_id]) if params[:event_batch_id].present?
    flags = flags.where(ingredient_tracker_id: params[:ingredient_tracker_id]) if params[:ingredient_tracker_id].present?
    if params.key?(:acknowledged)
      acknowledged = ActiveModel::Type::Boolean.new.cast(params[:acknowledged])
      flags = flags.where(acknowledged: acknowledged)
    end

    flags = flags.order(triggered_at: :desc, created_at: :desc)
    paginated_flags, pagination = paginate(flags)

  	  render_success({ anomaly_flags: paginated_flags.map { |flag| flag_payload(flag) } }, status: :ok, meta: { pagination: pagination, required_role: "owner", allowed_actions: %w[list update acknowledge] })
  end

  def update
    if @flag.acknowledged?
	  render_success(flag_payload(@flag), status: :ok, meta: { required_role: "owner", allowed_actions: %w[update acknowledge] })
    else
      @flag.acknowledge!
	    render_success(flag_payload(@flag), status: :ok, meta: { required_role: "owner", allowed_actions: %w[update acknowledge] })
    end
  end

  def acknowledge
    ids = Array(params[:ids]).map(&:to_i).reject(&:zero?)
	  return render_error(code: "invalid_ids", message: "Provide anomaly flag ids", status: :bad_request) if ids.empty?

    flags = @store.anomaly_flags.where(id: ids)

    flags.find_each do |flag|
      flag.acknowledge! unless flag.acknowledged?
    end

	  render_success({ acknowledged_ids: flags.pluck(:id) }, status: :ok, meta: { required_role: "owner", allowed_actions: %w[acknowledge] })
  end

  private

  def set_store
    @store = Store.find(params[:store_id])
  end

  def set_flag
    @flag = @store.anomaly_flags.find(params[:id])
  end

  def flag_payload(flag)
    {
      id: flag.id,
      store_id: flag.store_id,
      anomaly_rule_id: flag.anomaly_rule_id,
      event_batch_id: flag.event_batch_id,
      ingredient_tracker_id: flag.ingredient_tracker_id,
      message: flag.message,
      triggered_at: flag.triggered_at,
      acknowledged: flag.acknowledged,
      acknowledged_at: flag.acknowledged_at
    }
  end
end
