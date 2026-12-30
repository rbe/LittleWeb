#!/usr/bin/env ruby
# frozen_string_literal: true

require 'bundler/setup'

# sx: Secure Access
module SecureAccess
  require_relative '../http/filter_chain'
  require_relative 'filter/honeypot_filter'
  require_relative 'filter/csrf_token_filter'
  require_relative 'filter/authentication_filter'
  require_relative 'filter/authorization_filter'
  require_relative 'dispatcher/front_dispatcher'

  @http_filter_chain = [
    HttpFilter::HoneypotFilter.new,
    HttpFilter::CsrfTokenFilter.new,
    HttpFilter::AuthenticationFilter.new,
    HttpFilter::AuthorizationFilter.new
  ]

  def run
    cgi = CGI.new 'html5'
    request = HTTP::HttpRequest.new(cgi)
    response = HTTP::HttpResponse.new(cgi)
    HTTP::FilterChain.new(@http_filter_chain).filter(request, response)
    Dispatcher::FrontDispatcher.new(request, response).dispatch unless response.response_written
  rescue StandardError => e
    warn e.full_message(highlight: false)
    response&.server_error 'Internal server error' unless response&.response_written
  end

  module_function :run
end

SecureAccess.run
