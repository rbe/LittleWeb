# frozen_string_literal: true

require 'sqlite3'
require_relative '../config'

module Database
  # Every statement uses its own connection: a CGI process handles a single request
  module SimpleDb
    BUSY_TIMEOUT_MS = 5_000

    class << self
      # @param [String] stmt
      # @param [Array] binds Values for placeholders in stmt
      # @return [Array<Hash>] Rows
      def execute(stmt, binds = [])
        connect { |db| db.execute stmt, binds }
      end

      # @param [String] stmt
      # @param [Array] binds Values for placeholders in stmt
      # @return [Integer] Number of changed rows
      def update(stmt, binds = [])
        connect do |db|
          db.execute stmt, binds
          db.changes
        end
      end

      private

      def connect
        SQLite3::Database.open(Config::DB_FILE, results_as_hash: true) do |db|
          # Wait for other processes instead of failing at once
          db.busy_timeout = BUSY_TIMEOUT_MS
          yield db
        end
      end
    end
  end
end
