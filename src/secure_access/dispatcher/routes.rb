# frozen_string_literal: true

# sx: Secure Access
module SecureAccess
  # Dispatcher
  module Dispatcher
    require_relative '../controller/index_controller'
    require_relative '../controller/otp_registration_controller'
    require_relative '../controller/access_request_controller'
    require_relative '../controller/exchange_controller'
    require_relative '../controller/simple_proxy_controller'
    require_relative '../controller/debug_token_controller'

    # The only place that maps URLs to controllers and says which are public.
    # Everything else is protected.
    module Routes
      Route = Struct.new(:pattern, :controller, :public)

      ROUTES = [
        Route.new(%r{/registration\z}, Controller::OtpRegistrationController, true),
        Route.new(%r{/access_request\z}, Controller::AccessRequestController, true),
        Route.new(%r{/exchange\z}, Controller::ExchangeController, true),
        Route.new(%r{/\z}, Controller::IndexController, true),
        Route.new(%r{/debug_[^/]+\z}, Controller::DebugTokenController, false)
      ].freeze
      DEFAULT = Route.new(//, Controller::SimpleProxyController, false).freeze

      # @param [String] uri
      # @return [Route]
      def self.find(uri)
        ROUTES.find { |route| route.pattern.match?(uri) } || DEFAULT
      end
    end
  end
end
