# frozen_string_literal: true

require 'rotp'
require 'rqrcode'
require_relative '../config'
require_relative '../database/simple_db'

module Authentication
  # Time-based one-time passwords (OTP): registration and verification
  module TOTP
    class << self
      # Start (or restart) a registration, always with a new secret: a secret is shown only once,
      # and never again after the registration has been completed.
      # @param [String] user
      # @return [String, nil] QR code as SVG, nil if the user is already registered
      def register(user)
        secret = ROTP::Base32.random
        changes = Database::SimpleDb.update <<~SQL, [user, secret]
          INSERT INTO otp (user, secret) VALUES (?, ?)
          ON CONFLICT (user) DO UPDATE SET secret = excluded.secret WHERE validated_at IS NULL
        SQL
        qrcode totp(secret).provisioning_uri(user) if changes == 1
      end

      # @param [String] user
      # @param [String] otp
      # @return [Boolean] Is the user registered now?
      def complete_registration(user, otp)
        secret = find_secret user, registered: false
        return false unless secret && totp(secret).verify(otp)

        # Compare the secret again, someone could have restarted the registration in the meantime
        changes = Database::SimpleDb.update <<~SQL, [user, secret]
          UPDATE otp SET validated_at = datetime('now') WHERE user = ? AND secret = ? AND validated_at IS NULL
        SQL
        changes == 1
      end

      # A code can be used only once
      # @param [String] user
      # @param [String] otp
      def verify(user, otp)
        secret = find_secret user, registered: true
        otp_at = totp(secret).verify(otp) if secret
        return false unless otp_at

        # Check and remember in one statement: only one of two simultaneous requests can win
        changes = Database::SimpleDb.update <<~SQL, [otp_at, user, otp_at]
          UPDATE otp SET last_otp_at = ? WHERE user = ? AND (last_otp_at IS NULL OR last_otp_at < ?)
        SQL
        changes == 1
      end

      private

      # @param [String] user
      # @param [Boolean] registered Has the registration been completed?
      # @return [String, nil]
      def find_secret(user, registered:)
        rows = Database::SimpleDb.execute <<~SQL, [user, registered ? 1 : 0]
          SELECT secret FROM otp WHERE user = ? AND (validated_at IS NOT NULL) = ?
        SQL
        rows.first&.fetch 'secret'
      end

      def totp(secret)
        ROTP::TOTP.new secret, issuer: Config::OTP_ISSUER
      end

      def qrcode(uri)
        RQRCode::QRCode.new(uri).as_svg(
          color: '000', shape_rendering: 'crispEdges', module_size: 4, standalone: true, use_path: true
        )
      end
    end
  end
end
