# frozen_string_literal: true

# Runs the CGI script like fcgiwrap does.
# cd src && bundle exec ruby test/security_test.rb
require 'cgi'
require 'fileutils'
require 'mail'
require 'minitest/autorun'
require 'open3'
require 'rbconfig'
require 'rotp'
require 'socket'
require 'sqlite3'
require 'tmpdir'
require 'uri'

class SecurityTest < Minitest::Test
  parallelize_me!

  APP_DIR = File.expand_path('../secure_access', __dir__)
  USER = 'user@example.com'
  DOC = '/Gallimaufry/Doc/index.html'

  def setup
    @dir = Dir.mktmpdir
    write 'data/Gallimaufry/Doc/index.html', 'allowed document'
    write 'data/Gallimaufry/Doc/guide.adoc', "= Guide\n\nrendered *text*"
    write 'data/Gallimaufry/Secret/index.html', 'secret document'
    write 'data/Gallimaufry/access_request/index.html', 'x'
    write 'outside.html', 'outside document'
    write 'access.txt', "/Gallimaufry/Doc:#{USER}\n"
    @mails = Queue.new
    @smtp = TCPServer.new '127.0.0.1', 0
    @smtp_thread = Thread.new { loop { receive_mail @smtp.accept } }
    @env = {
      'TZ' => 'Europe/Berlin', 'GM_DB_FILE' => "#{@dir}/test.db", 'GM_BASE_DIR' => "#{@dir}/data",
      'GM_SECURE_LINK_TXT' => "#{@dir}/access.txt", 'GM_TOKEN_SECRET_FILE' => "#{@dir}/secret",
      'GM_EMAIL_HOST_FQDN' => '127.0.0.1', 'GM_EMAIL_HOST_PORT' => @smtp.addr[1].to_s,
      'GM_PUBLIC_URL' => 'https://docs.example.com', 'REQUEST_SCHEME' => 'http'
    }
    assert system(@env, RbConfig.ruby, 'fcgi_init.rb', chdir: APP_DIR)
  end

  def teardown
    @smtp_thread.kill
    @smtp.close
    FileUtils.rm_rf @dir
  end

  def test_login
    cookies = login
    assert_includes get(DOC, cookies), 'allowed document'
    assert_includes get('/Gallimaufry/Doc/guide.adoc', cookies), 'rendered <strong>text</strong>'
    assert_includes get("#{DOC}?v=1", cookies), 'allowed document'
    assert_match(/^Status: 403/i, get('/Gallimaufry/Secret/index.html', cookies))
  end

  def test_path_tricks
    cookies = login
    ['/Gallimaufry/Doc/../Secret/index.html', '/Gallimaufry/Doc/.!./Secret/index.html',
     '/Gallimaufry/Doc/../../../outside.html', '/Gallimaufry/access_request/../Secret/index.html'].each do |uri|
      [cookies, ''].each { |c| refute_match(/secret document|outside document/, get(uri, c), uri) }
    end
    assert_includes get('/Gallimaufry/debug_x/access_request1'), 'Access Request Form'
  end

  def test_token_signed_with_other_secret_is_rejected
    token = login[/sx_token=([^;]+)/, 1]
    File.write "#{@dir}/secret", 'x' * 64
    forged = "sx_token=#{token}; sx_hash=#{'A' * 43}"
    refute_includes get(DOC, forged), 'allowed document'
  end

  def test_registration_never_shows_a_secret_twice
    register
    secret = otp_secret
    refute_includes post('registration', user: USER), 'image/svg'
    assert_equal secret, otp_secret
  end

  def test_pending_registration_gets_new_secret
    post 'registration', user: USER
    first = otp_secret
    post 'registration', user: USER
    refute_equal first, otp_secret
  end

  def test_otp_of_other_user_is_rejected
    register
    token, hash = request_link
    register 'evil@example.org'
    code = otp_code('evil@example.org')
    assert_match(/^Status: 400/i, post('exchange', token:, hash:, user: 'evil@example.org', otp_code: code))
  end

  def test_csrf_token_is_required_and_used_once
    csrf = csrf_token
    assert_match(/CSRF token invalid/, request('POST', '/Gallimaufry/registration', body: { user: USER }))
    2.times.map { request('POST', '/Gallimaufry/registration', body: { user: USER, __csrf_token: csrf }) }
     .then do |first, second|
      assert_includes first, 'image/svg'
      assert_includes second, 'CSRF token invalid'
    end
  end

  def test_access_link_ignores_host_header_and_is_sent_to_listed_users_only
    request_link
    link = @last_mail[%r{https?://[^"]+/sx/exchange}]
    assert_equal 'https://docs.example.com/Gallimaufry/sx/exchange', link
    post 'access_request', user: 'evil@example.org', url: DOC
    assert_empty @mails
    assert_match(/^Status: 403/i, post('access_request', user: USER, url: '//evil.example.org/'))
  end

  def test_errors_do_not_leak_internals
    File.write "#{@dir}/test.db", 'not a database'
    response = get '/Gallimaufry/registration'
    assert_includes response, 'Internal server error'
    refute_includes response, '.rb'
  end

  private

  def write(file, content)
    path = "#{@dir}/#{file}"
    FileUtils.mkdir_p File.dirname(path)
    File.write path, content
  end

  def receive_mail(socket)
    socket.write "220 test\r\n"
    while (line = socket.gets)
      socket.write "#{line.start_with?('DATA') ? 354 : 250} ok\r\n"
      next unless line.start_with? 'DATA'

      mail = +''
      mail << line while (line = socket.gets) != ".\r\n"
      @mails << CGI.unescapeHTML(Mail.new(mail).html_part.decoded)
      socket.write "250 ok\r\n"
    end
  ensure
    socket.close
  end

  def request(method, uri, body: nil, cookies: '')
    form = body ? URI.encode_www_form(body) : ''
    env = @env.merge('REQUEST_METHOD' => method, 'REQUEST_URI' => uri, 'HTTP_HOST' => 'evil.example.org',
                     'QUERY_STRING' => uri.split('?', 2)[1].to_s, 'HTTP_COOKIE' => cookies,
                     'CONTENT_TYPE' => 'application/x-www-form-urlencoded',
                     'CONTENT_LENGTH' => form.bytesize.to_s)
    out, @stderr, = Open3.capture3(env, RbConfig.ruby, 'secure_access.rb', chdir: APP_DIR, stdin_data: form)
    out
  end

  def get(uri, cookies = '')
    request 'GET', uri, cookies:
  end

  def csrf_token
    get('/Gallimaufry/registration')[/name="__csrf_token"[^>]*value="([^"]+)"/, 1]
  end

  def post(action, params)
    request 'POST', "/Gallimaufry/#{action}", body: params.merge(__csrf_token: csrf_token)
  end

  def otp_secret(user = USER)
    SQLite3::Database.new("#{@dir}/test.db").get_first_value 'SELECT secret FROM otp WHERE user = ?', [user]
  end

  # Codes are valid for the current 30 seconds only, do not let one expire on its way
  def otp_code(user = USER)
    remaining = 30 - (Time.now.to_i % 30)
    sleep remaining if remaining < 8
    ROTP::TOTP.new(otp_secret(user)).now
  end

  def register(user = USER)
    post 'registration', user: user
    response = post 'registration', user: user, otp_code: otp_code(user)
    assert_includes response, 'successful', @stderr
  end

  def request_link
    response = post 'access_request', user: USER, url: DOC
    assert_includes response, 'Check your mails', @stderr
    @last_mail = @mails.pop timeout: 5
    @last_mail.match(/token=([^&]+)&hash=([^"]+)"/).captures
  end

  def login
    register
    token, hash = request_link
    response = post 'exchange', token:, hash:, otp_code: otp_code
    assert_match(/^Location: #{DOC}/i, response, @stderr)
    response.scan(/^Set-Cookie: (sx_\w+=[^;]+)/i).join('; ')
  end
end
