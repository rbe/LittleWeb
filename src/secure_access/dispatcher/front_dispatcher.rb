# frozen_string_literal: true

# sx: Secure Access
module SecureAccess
  # Dispatcher
  module Dispatcher
    require_relative 'routes'

    # Front dispatcher
    class FrontDispatcher
      def initialize(request, response)
        @request = request
        @response = response
      end

      # Dispatch
      def dispatch
        controller = Routes.find(@request.request_uri).controller.new(@request, @response)
        # Controller has already responded if request is not processable
        controller.process if controller.processable?
      end
    end
  end
end
