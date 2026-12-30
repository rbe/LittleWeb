# frozen_string_literal: true

# sx: Secure Access
module Authentication
  # I am a token
  # user,url,expires -> base64
  class SxToken
    require 'base64'
    require 'openssl'
    require_relative '../crypto/hash_generator'
    require_relative 'constants'

    attr_reader :user, :url, :expires, :hash

    # @param [String] user
    # @param [String] url
    # @param [Time] expires
    def with(user, url, expires = Time.now + Constants::EXPIRE_IN_SECONDS)
      @user = user
      @url = url
      @expires = expires
      sign
      self
    end

    # @param [String] token Base64 encoded string: user,url,expires
    def from_s(token)
      # SQLite would treat a binary string as BLOB
      decoded = Base64.urlsafe_decode64(token).force_encoding('UTF-8').split(',')
      raise ArgumentError, 'Malformed token' unless decoded.length == 3

      @user, @url, expires = decoded
      @expires = Time.at(expires.to_i)
      sign
      self
    rescue ArgumentError
      reset
      self
    end

    def to_base64(str)
      Base64.urlsafe_encode64(str, padding: false)
    end

    def to_s
      to_base64 "#{user},#{url},#{expires.to_i}"
    end

    # @param [HTTP::HttpRequest] request
    def bake_cookies(request)
      std = {
        'domain' => request.http_host_only,
        'path' => '/',
        'expires' => Time.now + Constants::EXPIRE_IN_SECONDS,
        'secure' => request.request_scheme == 'https',
        'httponly' => true
      }
      [
        HTTP::HttpResponse.create_cookie('sx_token', to_s, std),
        HTTP::HttpResponse.create_cookie('sx_hash', hash, std)
      ]
    end

    def timed_out?
      Time.now >= @expires
    end

    # @param [String] other
    def ===(other)
      other.instance_of?(String) && !@hash.nil? && OpenSSL.secure_compare(@hash, other)
    end

    private

    def sign
      @hash = Crypto::HashGenerator.new.make_hmac to_s
    end

    def reset
      @user = nil
      @url = nil
      @expires = nil
      @hash = nil
    end

    class << self
      # @param [String] token
      # @param [String] hash
      # @return [SxToken, nil] Token only if it is authentic and has not expired
      def verify(token, hash)
        sx_token = new.from_s token.to_s
        sx_token if sx_token === hash && !sx_token.timed_out?
      end
    end
  end
end
