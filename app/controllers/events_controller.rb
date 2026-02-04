class EventsController < ApplicationController
  before_action :set_store
  before_action :set_event_batch
  before_action -> { authenticate_ingest_actor!(@store) }

  def index
    events = @event_batch.events.order(:occurred_at, :id)
    render json: { events: events.map { |event| event_payload(event) } }, status: :ok
  end

  def create
    event = @event_batch.events.new(event_params.merge(store: @store))

    if event.save
      render json: event_payload(event), status: :created
    else
      render json: { error: "invalid_event", details: event.errors.full_messages }, status: :unprocessable_entity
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
end
