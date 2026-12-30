# frozen_string_literal: true

require 'mail'
require_relative '../config'

module SecureAccess
  # Email with the access link
  module AccessMail
    # @param [String] recipient
    # @param [String] subject
    # @param [String] html
    def self.deliver(recipient, subject, html)
      mail = Mail.new from: Config::EMAIL_FROM, to: recipient, subject: subject
      mail.html_part = Mail::Part.new content_type: 'text/html; charset=UTF-8', body: html
      mail.delivery_method :smtp, smtp_settings
      mail.deliver
    end

    def self.smtp_settings
      settings = { address: Config::EMAIL_HOST, port: Config::EMAIL_PORT, domain: Config::EMAIL_FROM_DOMAIN }
      return settings unless Config::EMAIL_PASSWORD

      settings.merge user_name: Config::EMAIL_FROM, password: Config::EMAIL_PASSWORD
    end
    private_class_method :smtp_settings
  end
end
