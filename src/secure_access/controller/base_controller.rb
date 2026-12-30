# frozen_string_literal: true

require 'slim'
require 'uri'
require_relative '../../config'
require_relative '../../http/csrf_token'

module SecureAccess
  module Controller
    # MVC - Controller
    # Subclasses implement get and post, everything they do not implement is not allowed.
    # Views are rendered in the context of the controller and can use its methods.
    class BaseController
      # @param [HTTP::HttpRequest] request
      # @param [HTTP::HttpResponse] response
      def initialize(request, response)
        @request = request
        @response = response
      end

      def process
        case @request.method
        when 'GET' then get
        when 'POST' then post
        else @response.method_not_allowed
        end
      end

      private

      def get
        @response.method_not_allowed
      end

      def post
        @response.method_not_allowed
      end

      # @param [String] path
      # @return [String] URL inside of this application
      def url_for(path)
        "#{Config::URL_PREFIX}/#{path}"
      end

      # @param [String] name Name of the template
      # @param [Hash] bindings Local variables for the template
      # @return [String] Rendered template
      def render_template(name, bindings = {}, &)
        Slim::Template.new("#{__dir__}/#{name}.slim").render(self, bindings, &)
      end

      # Respond with a page
      # @param [String] name Name of the view
      # @param [String] title
      # @param [Hash] bindings Local variables for the view
      def render_view(name, title:, **bindings)
        content = render_template "views/#{name}", bindings
        @response.success render_template('views/layout', title:) { content }
      end

      # @return [String, nil] Email address of the user, nil if it is missing or invalid
      def user_param
        @request.param('user')&.slice(URI::MailTo::EMAIL_REGEXP)
      end
    end
  end
end
