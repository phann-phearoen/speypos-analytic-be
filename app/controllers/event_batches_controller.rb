class EventBatchesController < ApplicationController
  before_action :set_store
  before_action -> { authenticate_ingest_actor!(@store) }
  before_action :set_event_batch, only: :show

  def index
    batches = @store.event_batches.order(business_date: :desc, created_at: :desc)
    render json: { event_batches: batches.map { |batch| event_batch_payload(batch) } }, status: :ok
  end

  def show
    render json: event_batch_payload(@event_batch, include_events: true), status: :ok
  end

  def create
    batch = @store.event_batches.new(event_batch_params)

    if batch.save
      render json: event_batch_payload(batch), status: :created
    else
      render json: { error: "invalid_event_batch", details: batch.errors.full_messages }, status: :unprocessable_entity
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
end
