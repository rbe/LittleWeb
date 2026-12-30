# frozen_string_literal: true

# OTP
module Authentication
  require_relative 'constants'

  # OTP
  class TOTP
    require 'rotp'
    require 'rqrcode'
    require_relative '../database/simple_db'

    # Start (or restart) a registration, always with a new secret: a secret is shown only once,
    # and never again after the registration has been completed.
    # => 'otpauth://totp/OTP_ISSUER:USER?secret=base32secret3232&issuer=OTP_ISSUER'
    # @param [String] user
    # @return [String, nil] SVG, nil if the user is already registered
    def generate_qrcode(user)
      secret = ROTP::Base32.random
      changes = Database::SimpleDb.update 'INSERT INTO otp (user, secret) VALUES (?, ?)' \
                                          ' ON CONFLICT (user) DO UPDATE SET secret = excluded.secret' \
                                          ' WHERE validated_at IS NULL',
                                          [user, secret]
      make_qrcode(secret, user) if changes == 1
    end

    # @param [String] user
    # @param [String] otp
    def verify_first_time(user, otp)
      secret = lookup_secret user, validated: false
      return false unless otp_valid? secret, otp

      changes = Database::SimpleDb.update 'UPDATE otp' \
                                          " SET validated_at = datetime('now', 'localtime')" \
                                          ' WHERE user = ? AND secret = ? AND validated_at IS NULL',
                                          [user, secret]
      changes == 1
    end

    # @param [String] user
    # @param [String] otp
    def verify(user, otp)
      otp_valid? lookup_secret(user, validated: true), otp
    end

    private

    def make_qrcode(secret, user)
      totp = ROTP::TOTP.new(secret, issuer: Constants::OTP_ISSUER)
      uri = totp.provisioning_uri(user)
      qrcode = RQRCode::QRCode.new(uri)
      qrcode.as_svg(
        color: '000',
        shape_rendering: 'crispEdges',
        module_size: 4,
        standalone: true,
        use_path: true
      )
    end

    def otp_valid?(secret, otp)
      return false unless secret

      totp = ROTP::TOTP.new(secret, issuer: Constants::OTP_ISSUER)
      !totp.verify(otp.to_s, after: Time.now.to_i - 30).nil?
    end

    # @param [String] user
    # @param [Boolean] validated Has the registration been completed?
    # @return [String] secret
    def lookup_secret(user, validated:)
      results = Database::SimpleDb.execute 'SELECT secret FROM otp' \
                                           " WHERE user = ? AND validated_at IS #{'NOT ' if validated}NULL",
                                           [user]
      results.first&.fetch('secret')
    end

    class << self
      def test_generate_qrcode
        totp = TOTP.new
        svg = totp.generate_qrcode 'ralf@example.com'
        File.write 'otp_qrcode.svg', svg
      end

      def test_verify(token)
        totp = TOTP.new
        p totp.verify 'ralf@example.com', token
      end
    end
  end
end
