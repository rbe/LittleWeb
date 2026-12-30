# frozen_string_literal: true

# sx: Secure Access
module SecureAccess
  # Who has access to which URL?
  # One entry per line: <url>:<user>
  # - url: a document, or a directory including everything below it
  # - user: an email address, or a domain (example.com or @example.com)
  module AccessList
    FILE = ENV['GM_SECURE_LINK_TXT'] || '/db/secure_access.txt'

    # @param [String] user
    # @param [String] url
    def self.access?(user, url)
      return false unless File.exist? FILE

      File.read(FILE).split.any? do |entry|
        entry_url, entry_user = entry.split(':', 2)
        url_match?(entry_url, url) && user_match?(entry_user, user)
      end
    end

    def self.url_match?(entry_url, url)
      return false if entry_url.empty?

      url == entry_url || url.start_with?("#{entry_url.chomp('/')}/")
    end

    def self.user_match?(entry_user, user)
      return false if entry_user.nil? || entry_user.empty?
      return user == entry_user if entry_user.match?(/.@/)

      user.end_with? "@#{entry_user.delete_prefix('@')}"
    end

    private_class_method :url_match?, :user_match?
  end
end
