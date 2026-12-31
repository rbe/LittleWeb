# frozen_string_literal: true

require_relative '../config'
require_relative 'controller/access_request_controller'
require_relative 'controller/debug_token_controller'
require_relative 'controller/document_controller'
require_relative 'controller/exchange_controller'
require_relative 'controller/index_controller'
require_relative 'controller/otp_registration_controller'

module SecureAccess
  # The only place that maps URLs to controllers and says which are public.
  # Everything else is a protected document.
  module Routes
    Route = Data.define(:controller, :public) do
      alias_method :public?, :public
    end

    ROUTES = {
      '/' => Route.new(Controller::IndexController, true),
      '/registration' => Route.new(Controller::OtpRegistrationController, true),
      '/access_request' => Route.new(Controller::AccessRequestController, true),
      '/exchange' => Route.new(Controller::ExchangeController, true),
      '/debug_token' => Route.new(Controller::DebugTokenController, false)
    }.transform_keys { |path| "#{Config::URL_PREFIX}#{path}" }.freeze
    DOCUMENT = Route.new(Controller::DocumentController, false)

    # @param [String] path
    # @return [Route]
    def self.find(path)
      ROUTES.fetch path, DOCUMENT
    end
  end
end
