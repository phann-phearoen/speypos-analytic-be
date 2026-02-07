class AnomalyRulesController < ApplicationController
  before_action :authenticate_user!
  before_action :set_store
  before_action -> { require_store_owner!(@store) }
  before_action :set_rule, only: %i[show update destroy]

  def index
    rules = @store.anomaly_rules.order(:name)
	  render_success({ anomaly_rules: rules.map { |r| rule_payload(r) } }, status: :ok, meta: { required_role: "owner", allowed_actions: %w[list create update delete] })
  end

  def show
	  render_success(rule_payload(@rule), status: :ok, meta: { required_role: "owner", allowed_actions: %w[show update delete] })
  end

  def create
    rule = @store.anomaly_rules.new(rule_params)

    if rule.save
	  render_success(rule_payload(rule), status: :created, meta: { required_role: "owner", allowed_actions: %w[show update delete] })
    else
	  render_error(code: "invalid_anomaly_rule", message: "Validation failed", details: rule.errors.full_messages, status: :unprocessable_entity)
    end
  end

  def update
    if @rule.update(rule_params)
	  render_success(rule_payload(@rule), status: :ok, meta: { required_role: "owner", allowed_actions: %w[show update delete] })
    else
	  render_error(code: "invalid_anomaly_rule", message: "Validation failed", details: @rule.errors.full_messages, status: :unprocessable_entity)
    end
  end

  def destroy
    @rule.destroy
    head :no_content
  end

  private

  def set_store
    @store = Store.find(params[:store_id])
  end

  def set_rule
    @rule = @store.anomaly_rules.find(params[:id])
  end

  def rule_params
    params.require(:anomaly_rule).permit(:name, :rule_type, :threshold_numeric, :threshold_percent, :enabled)
  end

  def rule_payload(rule)
    {
      id: rule.id,
      store_id: rule.store_id,
      name: rule.name,
      rule_type: rule.rule_type,
      enabled: rule.enabled,
      threshold_numeric: rule.threshold_numeric,
      threshold_percent: rule.threshold_percent
    }
  end
end
