# frozen_string_literal: true

require 'rack'
require_relative '../http/http_request'
require_relative '../http/http_response'
require_relative 'filter/routing_filter'
require_relative 'filter/honeypot_filter'
require_relative 'filter/csrf_token_filter'
require_relative 'filter/authentication_filter'
require_relative 'filter/authorization_filter'

# sx: Secure Access
module SecureAccess
  # Every request passes all filters in this order. The first one that writes a response ends it.
  FILTERS = [
    HttpFilter::RoutingFilter,
    HttpFilter::HoneypotFilter,
    HttpFilter::CsrfTokenFilter,
    HttpFilter::AuthenticationFilter,
    HttpFilter::AuthorizationFilter
  ].freeze

  class << self
    # Puma calls this for every request, several at the same time
    # @param [Hash<String, Object>] env Request as defined by Rack
    # @return [Array] Status, headers and body
    def call(env)
      response = HTTP::HttpResponse.new
      process HTTP::HttpRequest.new(env), response
      response.to_rack
    rescue Rack::BadRequest
      HTTP::HttpResponse.new.tap(&:bad_request).to_rack
    rescue StandardError => e
      warn e.full_message(highlight: false)
      HTTP::HttpResponse.new.tap(&:server_error).to_rack
    end

    private

    def process(request, response)
      answered = FILTERS.any? do |filter|
        filter.call request, response
        response.written?
      end
      request.route.controller.new(request, response).process unless answered
    end
  end
end
