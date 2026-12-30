# frozen_string_literal: true

module HTTP
  # Rack middleware that writes one line per request
  class RequestLog
    def initialize(app)
      @app = app
    end

    def call(env)
      start = Process.clock_gettime Process::CLOCK_MONOTONIC
      status, = response = @app.call(env)
      seconds = Process.clock_gettime(Process::CLOCK_MONOTONIC) - start
      # No query string, access links contain a token
      path = env['REQUEST_URI'].to_s[/\A[^?]*/]
      puts format('%<ip>s %<method>s %<path>s %<status>d %<seconds>.3fs',
                  ip: env['REMOTE_ADDR'], method: env['REQUEST_METHOD'], path:, status:, seconds:)
      response
    end
  end
end
