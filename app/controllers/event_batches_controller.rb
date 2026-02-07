class EventBatchesController < ApplicationController
  before_action :set_store
  before_action -> { authenticate_ingest_actor!(@store) }
  before_action :set_event_batch, only: :show

  def index
    batches = @store.event_batches.order(business_date: :desc, created_at: :desc)
    paginated_batches, pagination = paginate(batches)

	  render_success({ event_batches: paginated_batches.map { |batch| event_batch_payload(batch) } }, status: :ok, meta: { pagination: pagination, allowed_actions: %w[list create] })
  end

  def show
	  render_success(event_batch_payload(@event_batch, include_events: true), status: :ok)
  end

  def create
    batch = @store.event_batches.new(event_batch_params)
    payload = ingest_payload(action: "event_batch.create")

    ActiveSupport::Notifications.instrument("ingest.event_batch", payload) do |event_payload|
      if batch.save
        event_payload[:success] = true
        event_payload[:event_batch_id] = batch.id

        EvaluateAnomaliesJob.perform_later(batch.id)
	      render_success(event_batch_payload(batch), status: :created)
      else
        event_payload[:success] = false
        event_payload[:errors] = batch.errors.full_messages
	      render_error(code: "invalid_event_batch", message: "Validation failed", details: batch.errors.full_messages, status: :unprocessable_entity)
      end
    end
  end

  private

  def set_store
    @store = Store.find(params[:store_id])
  end

  def set_event_batch
    @event_batch = @store.event_batches.find(params[:id])
  end

  def event_batch_params
    params.require(:event_batch).permit(:business_date, :source)
  end

  def event_batch_payload(batch, include_events: false)
    payload = {
      id: batch.id,
      store_id: batch.store_id,
      business_date: batch.business_date,
      source: batch.source
    }

    if include_events
      payload[:events] = batch.events.order(:occurred_at, :id).map { |event| event_payload(event) }
    end

    payload
  end

  def event_payload(event)
    {
      id: event.id,
      store_id: event.store_id,
      event_batch_id: event.event_batch_id,
      event_type: event.event_type,
      payload: event.payload,
      occurred_at: event.occurred_at
    }
  end

  def ingest_payload(action:)
    actor = actor_metadata
    {
      action: action,
      store_id: @store.id,
      actor_type: actor[:actor_type],
      actor_id: actor[:actor_id],
      request_id: correlation_id
    }
  end
end
