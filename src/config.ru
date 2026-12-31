# frozen_string_literal: true

# Start of the application: bundle exec puma --config puma_config.rb
# Which URL is answered by whom? Everything else is 404 Not Found.

require 'rack'
require_relative 'config'
require_relative 'http/rate_limit'
require_relative 'http/request_log'
require_relative 'secure_access/init'
require_relative 'secure_access/secure_access'

use HTTP::RequestLog

map '/assets' do
  run Rack::Files.new(Config::ASSETS_DIR)
end

map Config::URL_PREFIX do
  use HTTP::RateLimit
  run SecureAccess
end
