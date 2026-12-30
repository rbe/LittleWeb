# frozen_string_literal: true

require 'cgi'

module HTTP
  # Helper for HTTP responses, a request can be answered only once
  class HttpResponse
    # Standard HTTP response headers
    STD_HEADERS = {
      'server' => 'RRS 1.0',
      'type' => 'text/plain',
      'charset' => 'UTF-8',
      'connection' => 'close',
      # Pages contain tokens and protected documents
      'cache-control' => 'no-store',
      # Rendered documents and inline SVG need inline styles
      'content-security-policy' => "default-src 'none';" \
        " script-src 'self';" \
        " connect-src 'self';" \
        " img-src 'self' data:;" \
        " style-src 'self' 'unsafe-inline';" \
        " font-src 'self';" \
        " base-uri 'self';" \
        " form-action 'self';" \
        " frame-ancestors 'none'",
      'x-content-type-options' => 'nosniff',
      # Access links have the token in their URL
      'referrer-policy' => 'no-referrer'
    }.freeze

    # @param [CGI] cgi
    def initialize(cgi)
      @cgi = cgi
      @written = false
    end

    def written?
      @written
    end

    # @param [String] body
    # @param [String] type
    # @param [Hash] headers
    def success(body, type: 'text/html', headers: {})
      respond 200, body, { 'type' => type, **headers }
    end

    # @param [String] url
    # @param [Array<String>] cookies
    def redirect(url, cookies: [])
      respond 302, '', { 'Location' => url, 'cookie' => cookies }
    end

    def bad_request(message = 'Bad request')
      respond 400, message
    end

    def forbidden(message = 'Forbidden')
      respond 403, message
    end

    def not_found(message = 'Not found')
      respond 404, message
    end

    def method_not_allowed(message = 'Method not allowed')
      respond 405, message
    end

    def server_error(message = 'Internal server error')
      respond 500, message
    end

    private

    def respond(status, body, headers = {})
      raise 'Response already written' if written?

      @cgi.out(STD_HEADERS.merge('status' => status, **headers)) { body }
      @written = true
    end
  end
end
