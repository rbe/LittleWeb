# frozen_string_literal: true

require_relative '../config'

module SecureAccess
  # Who has access to which URL?
  # One entry per line: <url>:<user>
  # - url: a document, or a directory including everything below it
  # - user: an email address, or a domain (example.com or @example.com)
  module AccessList
    class << self
      # @param [String] user
      # @param [String] url
      def access?(user, url)
        return false unless File.exist? Config::ACCESS_LIST_FILE

        File.read(Config::ACCESS_LIST_FILE).split.any? do |entry|
          entry_url, entry_user = entry.split(':', 2)
          url_match?(entry_url, url) && user_match?(entry_user, user)
        end
      end

      private

      def url_match?(entry_url, url)
        return false if entry_url.empty?

        url == entry_url || url.start_with?("#{entry_url.chomp('/')}/")
      end

      def user_match?(entry_user, user)
        return false if entry_user.nil? || entry_user.empty?
        return user == entry_user if entry_user.match?(/.@/)

        user.end_with? "@#{entry_user.delete_prefix('@')}"
      end
    end
  end
end
