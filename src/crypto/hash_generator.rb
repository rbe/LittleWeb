# frozen_string_literal: true

# Cryptographic functions
module Crypto
  # Create and verify keyed hashes (HMAC-SHA256).
  class HashGenerator
    require 'base64'
    require 'openssl'
    require 'securerandom'

    # Created by fcgi_init.rb, must never be committed
    SECRET_FILE = ENV['GM_TOKEN_SECRET_FILE'] || '/db/token_secret.txt'

    def initialize
      @secret = File.read(SECRET_FILE).strip
      raise "#{SECRET_FILE} is too short" if @secret.length < 32
    end

    # @param [String] str
    # @return [String] URL-safe Base64
    def make_hmac(str)
      Base64.urlsafe_encode64 OpenSSL::HMAC.digest('SHA256', @secret, str), padding: false
    end

    class << self
      # Create the secret unless there is one
      def ensure_secret
        File.open(SECRET_FILE, File::WRONLY | File::CREAT | File::EXCL, 0o600) do |f|
          f.write SecureRandom.hex(32)
        end
      rescue Errno::EEXIST
        # Keep existing secret
      end
    end
  end
end
