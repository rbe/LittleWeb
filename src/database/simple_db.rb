# frozen_string_literal: true

# Database
module Database
  DB_FILE = ENV['GM_DB_FILE'] || 'db/secure_access.db'

  # Simple database
  class SimpleDb
    require 'sqlite3'

    class << self
      # @param [String] stmt
      # @param [Boolean] single_tx
      def create_table(stmt, single_tx: false)
        SimpleDb.query do |db|
          db.transaction if single_tx
          db.execute stmt
          db.commit if single_tx
        end
      end

      # @param [String] stmt
      # @param [Array] binds Values for placeholders in stmt
      def execute(stmt, binds = [])
        SimpleDb.query { |db| db.execute stmt, binds }
      end

      # @param [String] stmt
      # @param [Array] binds Values for placeholders in stmt
      # @return [Integer] Number of changed rows
      def update(stmt, binds = [])
        SimpleDb.query do |db|
          db.execute stmt, binds
          db.changes
        end
      end

      def query(&block)
        return nil unless block_given?

        db = nil
        begin
          db = open_database
          block.call(db)
        rescue SQLite3::Exception => e
          raise e
        ensure
          db&.close
          # begin
          #  db&.close
          # rescue SQLite3::BusyException
          #  # p 'SQLite is busy while trying to close db'
          # end
        end
      end

      class << self
        def test_query
          SimpleDb.query do |db|
            db.execute <<-SQL
              CREATE TABLE IF NOT EXISTS csrf_token (
                csrf CHAR(44) UNIQUE,
                valid_until DATETIME DEFAULT (datetime('now', 'localtime', '+10 minutes'))
              )
            SQL
            db.execute 'INSERT INTO csrf_token (csrf) VALUES ("ABCDEFGHIJKLMNOPQRSTUVWXYZ123456")'
            results = db.query 'SELECT csrf FROM csrf_token'
            p results.inspect
            row = results.next
            p row['csrf']
            # results.each { |row| puts row }
          end
        end
      end

      private

      def open_database
        db = if File.exist? Database::DB_FILE
               SQLite3::Database.open Database::DB_FILE
             else
               SQLite3::Database.new Database::DB_FILE
             end
        db.results_as_hash = true
        db
      rescue SQLite3::Exception
        warn "Could not open database #{Database::DB_FILE}"
        raise
      end
    end
  end
end
