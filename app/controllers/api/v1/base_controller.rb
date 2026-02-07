module Api
  module V1
    class BaseController < ApplicationController
      skip_before_action :verify_authenticity_token, if: -> { request.format.json? }
      before_action :authenticate_user!

      private

      def render_error(message, status: :unprocessable_entity)
        render json: { error: message }, status: status
      end
    end
  end
end
