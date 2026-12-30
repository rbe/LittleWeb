# frozen_string_literal: true

require 'securerandom'
require_relative '../database/simple_db'

module HTTP
  # Every form contains a token that can be used only once
  module CsrfToken
    class << self
      # @return [String]
      def issue
        token = SecureRandom.base64 32
        Database::SimpleDb.execute "DELETE FROM csrf_token WHERE valid_until < datetime('now')"
        Database::SimpleDb.execute <<~SQL, [token]
          INSERT INTO csrf_token (csrf, valid_until) VALUES (?, datetime('now', '+5 minutes'))
        SQL
        token
      end

      # @param [String, nil] token
      # @return [Boolean] Was the token valid?
      def consume(token)
        changes = Database::SimpleDb.update "DELETE FROM csrf_token WHERE csrf = ? AND valid_until >= datetime('now')",
                                            [token]
        changes == 1
      end
    end
  end
end
