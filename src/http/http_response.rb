# frozen_string_literal: true

module HTTP
  # Helper for HTTP responses, a request can be answered only once
  class HttpResponse
    # Standard HTTP response headers
    STD_HEADERS = {
      'server' => 'RRS 1.0',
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

    # @return [Array, nil] Status, headers and body as defined by Rack, nil if there is no answer yet
    attr_reader :to_rack

    def written?
      !to_rack.nil?
    end

    # @param [String] body
    # @param [String] type
    # @param [Hash] headers
    def success(body, type: 'text/html', headers: {})
      respond 200, body, type:, headers:
    end

    # @param [String] url
    # @param [Array<String>] cookies
    def redirect(url, cookies: [])
      respond 302, '', headers: { 'location' => url, 'set-cookie' => cookies }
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

    def respond(status, body, type: 'text/plain', headers: {})
      raise 'Response already written' if written?

      @to_rack = [status, { **STD_HEADERS, 'content-type' => "#{type}; charset=UTF-8", **headers }, [body]]
    end
  end
end
