class EventsController < ApplicationController
  before_action :set_store
  before_action :set_event_batch
  before_action -> { authenticate_ingest_actor!(@store) }

  def index
    events = @event_batch.events.order(:occurred_at, :id)
    paginated_events, pagination = paginate(events)

	  render_success({ events: paginated_events.map { |event| event_payload(event) } }, status: :ok, meta: { pagination: pagination, allowed_actions: %w[list create] })
  end

  def create
    event = @event_batch.events.new(event_params.merge(store: @store))
    payload = ingest_payload(action: "event.create", event_batch_id: @event_batch.id)

    ActiveSupport::Notifications.instrument("ingest.event", payload) do |event_payload|
      if event.save
        event_payload[:success] = true
        event_payload[:event_id] = event.id
	      render_success(event_payload(event), status: :created)
      else
        event_payload[:success] = false
        event_payload[:errors] = event.errors.full_messages
	      render_error(code: "invalid_event", message: "Validation failed", details: event.errors.full_messages, status: :unprocessable_entity)
      end
    end
  end

  private

  def set_store
    @store = Store.find(params[:store_id])
  end

  def set_event_batch
    @event_batch = @store.event_batches.find(params[:event_batch_id])
  end

  def event_params
    params.require(:event).permit(:event_type, :occurred_at, payload: {})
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

  def ingest_payload(action:, event_batch_id:)
    actor = actor_metadata
    {
      action: action,
      store_id: @store.id,
      event_batch_id: event_batch_id,
      actor_type: actor[:actor_type],
      actor_id: actor[:actor_id],
      request_id: correlation_id
    }
  end
end
