# frozen_string_literal: true

# All settings come from the environment, and only from here
module Config
  # URL prefix of the application
  URL_PREFIX = ENV.fetch 'GM_URL_PREFIX', '/Gallimaufry'
  # Scheme and host for links in emails. Never use the Host header, clients can send anything.
  PUBLIC_URL = ENV.fetch 'GM_PUBLIC_URL', 'http://localhost:8080'
  # Where to find documents?
  BASE_DIR = ENV.fetch 'GM_BASE_DIR', '/data'
  # Stylesheet and icons, everybody can read them
  ASSETS_DIR = ENV.fetch 'GM_ASSETS_DIR', '/assets'

  DB_FILE = ENV.fetch 'GM_DB_FILE', '/db/secure_access.db'
  # Who has access to which document? See SecureAccess::AccessList
  ACCESS_LIST_FILE = ENV.fetch 'GM_SECURE_LINK_TXT', '/db/secure_access.txt'
  # Created by init.rb, must never be committed
  TOKEN_SECRET_FILE = ENV.fetch 'GM_TOKEN_SECRET_FILE', '/db/token_secret.txt'

  OTP_ISSUER = ENV.fetch 'GM_OTP_ISSUER', 'example.com'
  KROKI_URL = ENV.fetch 'GM_KROKI_URL', 'http://kroki:8000'

  EMAIL_HOST = ENV.fetch 'GM_EMAIL_HOST_FQDN', 'mailpit'
  EMAIL_PORT = ENV.fetch('GM_EMAIL_HOST_PORT', '1025').to_i
  EMAIL_FROM_DOMAIN = ENV.fetch 'GM_EMAIL_FROM_DOMAIN', 'example.com'
  EMAIL_FROM = ENV.fetch 'GM_EMAIL_FROM', 'gallimaufry@example.com'
  # Without a password, we do not log in to the mail server
  EMAIL_PASSWORD = ENV.fetch 'GM_EMAIL_PASSWORD', nil
end
