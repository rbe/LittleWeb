# frozen_string_literal: true

# sx: Secure Access
module SecureAccess
  # HTTP filter chain
  module HttpFilter
    # Check if the authenticated user has access to the requested URL
    class AuthorizationFilter
      require_relative '../access_list'
      require_relative '../dispatcher/routes'

      def filter(request, response, chain)
        response.forbidden 'Access denied' unless allowed?(request)
        chain.filter(request, response)
      end

      private

      def allowed?(request)
        return true if Dispatcher::Routes.find(request.request_uri).public

        request.authenticated? && AccessList.access?(request[:token].user, request.request_uri)
      end
    end
  end
end
