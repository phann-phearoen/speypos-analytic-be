class ApplicationController < ActionController::API
	include ActionController::Cookies
	include Authentication
	include Authorization
	include ApiResponse
	include Pagination

	rescue_from ActiveRecord::RecordNotFound, with: :render_not_found

	private

	def actor_metadata
		return { actor_type: "store_client", actor_id: current_store_client.id } if current_store_client
		return { actor_type: "user", actor_id: current_user.id } if current_user

		{ actor_type: "anonymous", actor_id: nil }
	end

	def correlation_id
		request.request_id
	end

	def render_not_found(error)
		render_error(code: "not_found", message: "Not found", details: [error.message], status: :not_found)
	end
end
