# frozen_string_literal: true

require 'base64'
require 'json'
require_relative '../crypto/signature'

module Authentication
  # I am a signed statement about a user, readable by everyone, but only we can issue it.
  #
  # The purpose says what the token proves, one can never be used as the other:
  # - link: the user can read the mailbox
  # - session: the user can read the mailbox and has entered a valid OTP
  SxToken = Data.define(:purpose, :user, :url, :expires) do
    # @return [String] payload.signature
    def to_s
      payload = Base64.urlsafe_encode64 JSON.generate([purpose, user, url, expires.to_i]), padding: false
      "#{payload}.#{Crypto::Signature.sign payload}"
    end

    def expired?
      Time.now >= expires
    end

    class << self
      # @param [String] purpose link or session
      # @param [String] user
      # @param [String] url
      def issue(purpose, user, url)
        two_hours = 2 * 60 * 60
        new purpose:, user:, url:, expires: Time.at(Time.now.to_i + two_hours)
      end

      # @param [String, nil] str
      # @param [String] purpose link or session
      # @return [SxToken, nil] Token only if it is authentic, made for this purpose and has not expired
      def verify(str, purpose)
        payload, signature = str.to_s.split('.', 2)
        # Look into the payload only after we know that it is ours
        return unless signature && Crypto::Signature.valid?(payload, signature)

        *fields, expires = JSON.parse Base64.urlsafe_decode64(payload)
        token = new(*fields, Time.at(expires))
        token if token.purpose == purpose && !token.expired?
      end
    end
  end
end
