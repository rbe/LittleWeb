# frozen_string_literal: true

# One process, up to 10 requests at the same time
workers 0
threads 1, 10
bind "tcp://0.0.0.0:#{ENV.fetch 'GM_PORT', '8080'}"

# Do not show details of errors to clients
environment 'production'

# Our forms are small
http_content_length_limit 1024 * 1024
