# frozen_string_literal: true

require 'base64'
require_relative '../../authentication/totp'
require_relative 'base_controller'

module SecureAccess
  module Controller
    # Register for OTP in two steps: scan the QR code, then prove it with a first code
    class OtpRegistrationController < BaseController
      TITLE = 'OTP Registration'

      private

      def get
        render_form
      end

      def post
        user = user_param
        return render_form message: 'Please enter your email address' unless user

        otp = @request.param 'otp_code'
        otp ? complete_registration(user, otp) : start_registration(user)
      end

      def render_form(message: nil)
        render_view 'otp_registration_form', title: TITLE, message:
      end

      def start_registration(user)
        svg = Authentication::TOTP.register user
        return render_form message: 'User is already registered' unless svg

        render_view 'otp_registration_qrcode_form', title: TITLE, user:, otp_svg: Base64.strict_encode64(svg)
      end

      def complete_registration(user, otp)
        ok = Authentication::TOTP.complete_registration user, otp
        render_view ok ? 'otp_registration_success' : 'otp_registration_error', title: TITLE, user:
      end
    end
  end
end
