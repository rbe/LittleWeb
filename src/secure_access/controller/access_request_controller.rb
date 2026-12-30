# frozen_string_literal: true

require_relative '../../authentication/sx_token'
require_relative '../../http/http_request'
require_relative '../access_list'
require_relative 'base_controller'

module SecureAccess
  module Controller
    # Request access to a document: users with access get an email with a link
    class AccessRequestController < BaseController
      private

      def get
        return @response.bad_request 'Invalid URL' unless url_param

        render_view 'access_request_form', title: 'Access Request', url: url_param
      end

      def post
        user = user_param
        url = url_param
        return @response.bad_request 'Invalid user or URL' unless user && url

        # Same page in any case, do not tell who has access
        send_link user, url if AccessList.access? user, url
        render_view 'access_mail_sent', title: 'Access Request'
      end

      # @return [String, nil] URL inside of this application, never redirect to other hosts
      def url_param
        url = @request.param('url')&.slice(HTTP::HttpRequest::PATH)
        url if url&.start_with? url_for('')
      end

      def send_link(user, url)
        # The form does not need the slow mail gem
        require_relative '../access_mail'
        token = Authentication::SxToken.issue 'link', user, url
        link = "#{Config::PUBLIC_URL}#{url_for 'exchange'}?token=#{token}"
        AccessMail.deliver user, "Access to #{url}", render_template('emails/token_exchange', token:, link:)
      end
    end
  end
end
