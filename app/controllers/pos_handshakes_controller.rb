class PosHandshakesController < ApplicationController
  def create
    client = authenticate_store_client_by_key!(touch_last_seen: false)
    store = client.store

    now = Time.current
    client.update!(linked_at: client.linked_at || now, last_seen_at: now)

    render_success(
      {
        store: {
          id: store.id,
          name: store.name,
          timezone: store.timezone
        },
        store_client: {
          id: client.id,
          name: client.name,
          linked_at: client.linked_at,
          last_seen_at: client.last_seen_at
        }
      },
      status: :ok,
      meta: { allowed_actions: %w[handshake] }
    )
  end
end
