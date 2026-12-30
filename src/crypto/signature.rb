# frozen_string_literal: true

require 'base64'
require 'openssl'
require 'securerandom'
require_relative '../config'

module Crypto
  # Sign strings, so that we can recognize what we have issued (HMAC-SHA256)
  module Signature
    MIN_SECRET_LENGTH = 32

    class << self
      # @param [String] str
      # @return [String] URL-safe Base64
      def sign(str)
        Base64.urlsafe_encode64 OpenSSL::HMAC.digest('SHA256', secret, str), padding: false
      end

      # @param [String] str
      # @param [String] signature
      def valid?(str, signature)
        OpenSSL.secure_compare sign(str), signature
      end

      # Create the secret unless there is one
      def ensure_secret
        File.open(Config::TOKEN_SECRET_FILE, File::WRONLY | File::CREAT | File::EXCL, 0o600) do |f|
          f.write SecureRandom.hex(32)
        end
      rescue Errno::EEXIST
        # Keep existing secret
      end

      private

      def secret
        secret = File.read(Config::TOKEN_SECRET_FILE).strip
        raise "#{Config::TOKEN_SECRET_FILE} is too short" if secret.length < MIN_SECRET_LENGTH

        secret
      end
    end
  end
end
