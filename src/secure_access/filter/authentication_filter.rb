# frozen_string_literal: true

require 'rack'
require_relative '../../authentication/sx_token'
require_relative '../../config'

module SecureAccess
  module HttpFilter
    # Who is it? Without a valid session, continue with the form to request access.
    module AuthenticationFilter
      def self.call(request, response)
        return if request.route.public?

        request.token = Authentication::SxToken.verify request.cookie('sx_token'), 'session'
        return if request.token

        response.redirect "#{Config::URL_PREFIX}/access_request?url=#{Rack::Utils.escape request.path}"
      end
    end
  end
end
