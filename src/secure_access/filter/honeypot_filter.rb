# frozen_string_literal: true

module SecureAccess
  module HttpFilter
    # Humans do not see the field 'username', but bots fill it in
    module HoneypotFilter
      def self.call(request, response)
        response.bad_request if request.param 'username'
      end
    end
  end
end
