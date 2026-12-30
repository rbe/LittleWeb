# frozen_string_literal: true

# sx: Secure Access
module SecureAccess
  # Controller
  module Controller
    require_relative '../../http/controller'

    # Exchange link with token and hash to cookies
    # Perform 2FA through OTP
    class ExchangeController < HTTP::Controller
      require_relative '../../authentication/sx_token'
      require_relative '../../authentication/totp'

      def processable?
        unless @request.query_value? 'token', 'hash'
          @response.bad_request 'No token'
          return false
        end
        @token = Authentication::SxToken.verify @request.query_value('token'), @request.query_value('hash')
        unless @token
          @response.bad_request 'Invalid token'
          return false
        end
        true
      end

      def process
        case @request.request_method
        when 'GET'
          render_otp_form
        when 'POST'
          process_exchange_with_otp_code
        else
          @response.method_not_allowed
        end
      end

      private

      def render_otp_form
        bindings = {
          '__csrf_token': HTTP::CsrfToken.new,
          token: @token,
          hash: @token.hash,
          message: messages_as_html
        }
        render_view 'controller/views/exchange_form.slim', bindings
      end

      def process_exchange_with_otp_code
        # The token's user, not a user sent with the form
        ok = Authentication::TOTP.new.verify @token.user, @request.query_value('otp_code')
        return @response.bad_request 'Bad OTP' unless ok

        @response.redirect @token.url, @token.bake_cookies(@request)
      end
    end
  end
end
