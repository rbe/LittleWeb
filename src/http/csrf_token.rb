# frozen_string_literal: true

# HTTP
module HTTP
  # CSRF
  class CsrfToken
    require 'securerandom'
    require 'digest'
    require_relative '../database/simple_db'

    def initialize
      @token = CsrfToken.generate_token
      Database::SimpleDb.execute "DELETE FROM csrf_token WHERE valid_until < datetime('now', 'localtime')"
      Database::SimpleDb.execute 'INSERT INTO csrf_token (csrf) VALUES (?)', [@token]
    end

    def to_s
      @token
    end

    class << self
      # A token can be used only once
      # @param [String, nil] value
      # @return [Boolean] Was the token valid?
      def consume(value)
        changes = Database::SimpleDb.update 'DELETE FROM csrf_token' \
                                            " WHERE csrf = ? AND valid_until >= datetime('now', 'localtime')",
                                            [value]
        changes == 1
      end

      def generate_token
        Digest::SHA2.new(256).base64digest SecureRandom.alphanumeric
      end

      def test_generate_token
        (1..10).each do |x|
          d = generate_token
          p "#{x}: #{d} -> #{d.length}"
        end
      end
    end
  end
end
