# frozen_string_literal: true

require_relative 'base_controller'

module SecureAccess
  module Controller
    # Show who is logged in, and for how long
    class DebugTokenController < BaseController
      private

      def get
        render_view 'debug_token', title: 'Debug Token', token: @request.token
      end
    end
  end
end
