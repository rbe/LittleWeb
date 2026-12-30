# frozen_string_literal: true

require_relative '../../http/csrf_token'

module SecureAccess
  module HttpFilter
    # There's no HTTP POST from other sites or without a CSRF token
    module CsrfTokenFilter
      def self.call(request, response)
        return unless request.post?
        return if !request.cross_site? && HTTP::CsrfToken.consume(request.param('__csrf_token'))

        response.bad_request 'CSRF token invalid'
      end
    end
  end
end
