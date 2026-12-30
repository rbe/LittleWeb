# frozen_string_literal: true

require_relative '../config'

module SecureAccess
  # Loaded on first use: a CGI process needs only one of them, and their gems are slow to load
  module Controller
    autoload :AccessRequestController, "#{__dir__}/controller/access_request_controller"
    autoload :DebugTokenController, "#{__dir__}/controller/debug_token_controller"
    autoload :DocumentController, "#{__dir__}/controller/document_controller"
    autoload :ExchangeController, "#{__dir__}/controller/exchange_controller"
    autoload :IndexController, "#{__dir__}/controller/index_controller"
    autoload :OtpRegistrationController, "#{__dir__}/controller/otp_registration_controller"
  end

  # The only place that maps URLs to controllers and says which are public.
  # Everything else is a protected document.
  module Routes
    Route = Data.define(:controller_name, :public) do
      alias_method :public?, :public

      def controller
        Controller.const_get controller_name
      end
    end

    ROUTES = {
      '/' => Route.new(:IndexController, true),
      '/registration' => Route.new(:OtpRegistrationController, true),
      '/access_request' => Route.new(:AccessRequestController, true),
      '/exchange' => Route.new(:ExchangeController, true),
      '/debug_token' => Route.new(:DebugTokenController, false)
    }.transform_keys { |path| "#{Config::URL_PREFIX}#{path}" }.freeze
    DOCUMENT = Route.new(:DocumentController, false)

    # @param [String] path
    # @return [Route]
    def self.find(path)
      ROUTES.fetch path, DOCUMENT
    end
  end
end
