# frozen_string_literal: true

# sx: Secure Access
module SecureAccess
  # Configuration
  class Constants
    # URL prefix
    URL_PREFIX = ENV['GM_URL_PREFIX'] || '/Gallimaufry'
    # Scheme and host for links in emails. Never use the Host header, clients can send anything.
    PUBLIC_URL = ENV['GM_PUBLIC_URL'] || 'http://localhost:8080'
    # Where to find resources?
    BASE_DIR = ENV['GM_BASE_DIR'] || '/data'
    # E-Mail
    EMAIL_HOST_FQDN = ENV['GM_EMAIL_HOST_FQDN'] || 'mailhog'
    EMAIL_HOST_PORT = (ENV['GM_EMAIL_HOST_PORT'] || '1025').to_i
    EMAIL_FROM_DOMAIN = ENV['GM_EMAIL_FROM_DOMAIN'] || 'example.com'
    EMAIL_FROM = ENV['GM_EMAIL_FROM'] || 'gallimaufry@example.com'
    EMAIL_PASSWORD = ENV['GM_EMAIL_PASSWORD'] || 'pa55word'
  end
end
