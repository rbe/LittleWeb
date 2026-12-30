#!/usr/bin/env ruby
# frozen_string_literal: true

# Prepare secret and database, runs on every start of the container

require 'bundler/setup'
require_relative '../crypto/signature'
require_relative '../database/simple_db'

Crypto::Signature.ensure_secret

# All times are UTC
Database::SimpleDb.execute <<~SQL
  CREATE TABLE IF NOT EXISTS csrf_token (
      csrf CHAR(44) NOT NULL UNIQUE
    , valid_until DATETIME NOT NULL
  )
SQL
Database::SimpleDb.execute <<~SQL
  CREATE TABLE IF NOT EXISTS otp (
      created_at DATETIME DEFAULT CURRENT_TIMESTAMP
    , validated_at DATETIME CHECK(validated_at >= created_at)
    , user VARCHAR(50) NOT NULL CHECK(user <> '') UNIQUE
    , secret CHAR(32) NOT NULL CHECK(secret <> '') UNIQUE
    , last_otp_at INTEGER
  )
SQL

# Databases created before codes could be used only once
otp_columns = Database::SimpleDb.execute('PRAGMA table_info(otp)').map { |column| column['name'] }
Database::SimpleDb.execute 'ALTER TABLE otp ADD COLUMN last_otp_at INTEGER' unless otp_columns.include? 'last_otp_at'
