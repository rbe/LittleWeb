# frozen_string_literal: true

# sx: Secure Access
module SecureAccess
  # HTTP request filter chain
  module HttpFilter
    # Validate sx_token
    class AuthenticationFilter
      require_relative '../../authentication/sx_token'
      require_relative '../dispatcher/routes'

      def filter(request, response, chain)
        authenticate request unless Dispatcher::Routes.find(request.request_uri).public
        chain.filter(request, response)
      end

      private

      # Show form to request access unless there is a valid token
      def authenticate(request)
        hash = request.cookie_value 'sx_hash'
        token = Authentication::SxToken.verify request.cookie_value('sx_token'), hash
        if token
          request.authenticate token, hash
        else
          request.modify method: 'GET', uri: '/sx/access_request'
        end
      end
    end
  end
end
