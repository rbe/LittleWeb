# frozen_string_literal: true

require_relative '../../config'
require_relative '../routes'

module SecureAccess
  module HttpFilter
    # Find the route once, so that all filters and the dispatcher agree on it
    module RoutingFilter
      def self.call(request, response)
        return response.bad_request 'Invalid URL' unless request.path

        # Relative links need the slash
        return response.redirect "#{Config::URL_PREFIX}/" if request.path == Config::URL_PREFIX

        request.route = Routes.find request.path
      end
    end
  end
end
