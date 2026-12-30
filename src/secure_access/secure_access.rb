#!/usr/bin/env ruby
# frozen_string_literal: true

require 'bundler/setup'
require 'cgi'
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
    def run
      # The block keeps CGI from raising an error for invalid encodings, HttpRequest checks them
      cgi = CGI.new { |_name, _value| nil }
      response = HTTP::HttpResponse.new cgi
      process HTTP::HttpRequest.new(cgi), response
    rescue StandardError => e
      warn e.full_message(highlight: false)
      response.server_error unless response.nil? || response.written?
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

SecureAccess.run
