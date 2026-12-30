# frozen_string_literal: true

require 'cgi'
require_relative '../../authentication/sx_token'
require_relative '../../authentication/totp'
require_relative 'base_controller'

module SecureAccess
  module Controller
    # Exchange the link from the email for a session cookie
    # Perform 2FA through OTP
    class ExchangeController < BaseController
      def process
        @token = Authentication::SxToken.verify @request.param('token'), 'link'
        return @response.bad_request 'Invalid token' unless @token

        super
      end

      private

      def get
        render_view 'exchange_form', title: 'Access Request', token: @token
      end

      def post
        # The token's user, not a user sent with the form
        ok = Authentication::TOTP.verify @token.user, @request.param('otp_code').to_s
        return @response.bad_request 'Bad OTP' unless ok

        session = Authentication::SxToken.issue 'session', @token.user, @token.url
        @response.redirect @token.url, cookies: [session_cookie(session)]
      end

      # Without a domain, browsers send the cookie to this host only
      # @param [SxToken] session
      # @return [String] CGI::Cookie does not know SameSite
      def session_cookie(session)
        cookie = CGI::Cookie.new 'name' => 'sx_token', 'value' => session.to_s, 'path' => '/',
                                 'expires' => session.expires, 'httponly' => true,
                                 'secure' => Config::PUBLIC_URL.start_with?('https:')
        "#{cookie}; SameSite=Lax"
      end
    end
  end
end
