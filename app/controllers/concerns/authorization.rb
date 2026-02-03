module Authorization
  extend ActiveSupport::Concern

  # Ensure the current user is a store member.
  def require_store_member!(store)
    authorize_store!(store) { store.store_users.exists?(user_id: current_user.id) }
  end

  # Ensure the current user is the store owner.
  def require_store_owner!(store)
    authorize_store!(store) { store.owner_user_id == current_user.id }
  end

  private

  def authorize_store!(store)
    raise AuthorizationError, "Not authorized for this store" unless current_user && yield
    true
  end
end
