# frozen_string_literal: true

require_relative '../access_list'

module SecureAccess
  module HttpFilter
    # Does the authenticated user have access to the requested URL?
    module AuthorizationFilter
      def self.call(request, response)
        return if request.route.public?

        response.forbidden 'Access denied' unless AccessList.access? request.token.user, request.path
      end
    end
  end
end
