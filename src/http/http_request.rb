# frozen_string_literal: true

require 'rack'

module HTTP
  # Helper for HTTP requests.
  # Values are returned as the client sent them: reject what is invalid, never try to repair it.
  class HttpRequest
    # No empty segments, and none starting with a dot: no '..' and no hidden files
    PATH = %r{\A(/[A-Za-z0-9+,_=@-][A-Za-z0-9+,._=@-]*)*/?\z}

    # Filters add what they have found out: route (which controller?) and token (who is it?)
    attr_accessor :route, :token
    attr_reader :method

    # @param [Hash<String, Object>] env Request as defined by Rack
    def initialize(env)
      @rack = Rack::Request.new env
      @method = env['REQUEST_METHOD']
      @uri = env['REQUEST_URI'].to_s
      @fetch_site = env['HTTP_SEC_FETCH_SITE']
    end

    # @return [String, nil] Path without query string, nil if it is invalid
    def path
      @uri[/\A[^?]*/][PATH]
    end

    def post?
      @method == 'POST'
    end

    # Did a page of another site send this request? Old browsers do not tell.
    def cross_site?
      ![nil, 'same-origin', 'none'].include? @fetch_site
    end

    # @param [String] name
    # @return [String, nil] Value of a form (POST) or query parameter, nil if it is missing or empty
    # @raise [Rack::BadRequest] The client sent something that is not a list of parameters
    def param(name)
      text((post? ? @rack.POST : @rack.GET)[name])
    end

    # @param [String] name
    # @return [String, nil]
    def cookie(name)
      text @rack.cookies[name]
    end

    private

    # Uploaded files and lists are no strings
    def text(value)
      value if value.is_a?(String) && value.valid_encoding? && !value.empty?
    end
  end
end
