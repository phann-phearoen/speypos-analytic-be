class ApplicationController < ActionController::API
	include ActionController::Cookies
	include Authentication
	include Authorization
	include ApiResponse
	include Pagination

	private

	def actor_metadata
		return { actor_type: "store_client", actor_id: current_store_client.id } if current_store_client
		return { actor_type: "user", actor_id: current_user.id } if current_user

		{ actor_type: "anonymous", actor_id: nil }
	end

	def correlation_id
		request.request_id
	end
end
