# frozen_string_literal: true

module HTTP
  # Rack middleware against guessing codes and flooding mailboxes. All forms use POST:
  # every client can send 6 at once, and then one more every 6 seconds.
  class RateLimit
    BURST = 6
    SECONDS_PER_POST = 6

    def initialize(app)
      @app = app
      @mutex = Mutex.new
      # Client => when are all of its posts forgotten?
      @forgotten_at = {}
    end

    def call(env)
      return @app.call env if env['REQUEST_METHOD'] != 'POST' || allowed?(env['REMOTE_ADDR'])

      [429, { 'content-type' => 'text/plain' }, ['Too many requests']]
    end

    private

    # Several threads can ask at the same time
    def allowed?(client)
      now = Process.clock_gettime Process::CLOCK_MONOTONIC
      @mutex.synchronize do
        @forgotten_at.delete_if { |_client, time| time <= now }
        forgotten_at = @forgotten_at.fetch(client, now) + SECONDS_PER_POST
        return false if forgotten_at > now + (BURST * SECONDS_PER_POST)

        @forgotten_at[client] = forgotten_at
        true
      end
    end
  end
end
