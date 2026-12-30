# frozen_string_literal: true

require_relative 'base_controller'

module SecureAccess
  module Controller
    # Index page
    class IndexController < BaseController
      private

      def get
        render_view 'index_page', title: 'I am Gallimaufry'
      end
    end
  end
end
