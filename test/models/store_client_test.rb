require "test_helper"

class StoreClientTest < ActiveSupport::TestCase
  fixtures :stores, :store_clients

  test "api key digest is generated on create" do
    client = StoreClient.new(store: stores(:one), name: "POS Fresh")

    assert client.valid?
    assert client.plaintext_api_key.present?
    assert client.api_key_digest.present?

    client.save!
    assert client.authenticate_api_key(client.plaintext_api_key)
  end

  test "rotate regenerates digest and plaintext" do
    client = store_clients(:main_client)
    original_digest = client.api_key_digest

    new_key = client.rotate_api_key!
    client.reload

    assert_not_equal original_digest, client.api_key_digest
    assert client.authenticate_api_key(new_key)
  end
end
