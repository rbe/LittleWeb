# frozen_string_literal: true

# Every test starts its own server and sends real requests.
# cd src && bundle exec ruby test/security_test.rb
require 'cgi/escape'
require 'fileutils'
require 'mail'
require 'minitest/autorun'
require 'net/http'
require 'rbconfig'
require 'rotp'
require 'socket'
require 'sqlite3'
require 'tmpdir'
require 'uri'

class SecurityTest < Minitest::Test
  parallelize_me!

  APP_DIR = File.expand_path('..', __dir__)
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
      'TZ' => 'Europe/Berlin', 'GM_PORT' => '0', 'GM_ASSETS_DIR' => "#{@dir}/assets",
      'GM_DB_FILE' => "#{@dir}/test.db", 'GM_BASE_DIR' => "#{@dir}/data",
      'GM_SECURE_LINK_TXT' => "#{@dir}/access.txt", 'GM_TOKEN_SECRET_FILE' => "#{@dir}/secret",
      'GM_EMAIL_HOST_FQDN' => '127.0.0.1', 'GM_EMAIL_HOST_PORT' => @smtp.addr[1].to_s,
      'GM_PUBLIC_URL' => 'https://docs.example.com'
    }
    init
  end

  def teardown
    stop_server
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

  def test_diagram_is_fetched_from_kroki
    kroki = TCPServer.new '127.0.0.1', 0
    server = Thread.new { answer_with_svg kroki.accept }
    write 'data/Gallimaufry/Doc/diagram.adoc', "[plantuml]\n----\nA -> B\n----\n"
    @env['GM_KROKI_URL'] = "http://127.0.0.1:#{kroki.addr[1]}"
    cookies = login
    diagram = get('/Gallimaufry/Doc/diagram.adoc', cookies)[/src="([^"]+\.svg)"/, 1]
    assert diagram, server_log
    assert_includes get("/Gallimaufry/Doc/#{diagram}", cookies), '<svg/>'
  ensure
    server.kill
    kroki.close
  end

  def test_path_tricks
    cookies = login
    File.symlink "#{@dir}/data/Gallimaufry/Secret/index.html", "#{@dir}/data/Gallimaufry/Doc/link.html"
    write 'data/Gallimaufry/Doc/.hidden/index.html', 'secret document'
    ['/Gallimaufry/Doc/../Secret/index.html', '/Gallimaufry/Doc/.!./Secret/index.html',
     '/Gallimaufry/Doc/../../../outside.html', '/Gallimaufry/access_request/../Secret/index.html',
     '/Gallimaufry/Doc/%2e%2e/Secret/index.html', '/Gallimaufry/Doc//index.html',
     '/Gallimaufry/Doc/link.html', '/Gallimaufry/Doc/.hidden/index.html'].each do |uri|
      [cookies, ''].each { |c| refute_match(/secret document|outside document/, get(uri, c), uri) }
    end
  end

  def test_login_is_required
    [DOC, '/Gallimaufry/debug_token', '/Gallimaufry/Doc/access_request'].each do |uri|
      assert_match(%r{^Location: /Gallimaufry/access_request\?url=#{Regexp.escape CGI.escape(uri)}\r$}, get(uri), uri)
    end
    assert_includes get("/Gallimaufry/access_request?url=#{CGI.escape DOC}"), %(name="url" type="hidden" value="#{DOC}")
    assert_match(/^Status: 400/i, get('/Gallimaufry/access_request?url=//evil.example.org/'))
  end

  def test_token_signed_with_other_secret_is_rejected
    cookies = login
    File.write "#{@dir}/secret", 'x' * 64
    refute_includes get(DOC, cookies), 'allowed document'
  end

  def test_link_is_not_a_session
    register
    refute_includes get(DOC, "sx_token=#{request_link}"), 'allowed document'
  end

  def test_session_is_not_a_link
    session = login.delete_prefix 'sx_token='
    assert_match(/^Status: 400/i, get("/Gallimaufry/exchange?token=#{session}"))
  end

  def test_otp_is_used_once
    register
    token = request_link
    code = otp_code
    assert_match(/^Status: 302/i, post('exchange', token:, otp_code: code))
    assert_match(/^Status: 400/i, post('exchange', token:, otp_code: code))
  end

  def test_session_cookie_attributes
    register
    response = post 'exchange', token: request_link, otp_code: otp_code
    cookie = response[/^Set-Cookie: .*$/i]
    ['; secure', '; httponly', '; samesite=lax'].each { |attribute| assert_includes cookie.downcase, attribute }
    refute_match(/domain=/i, cookie)
  end

  def test_only_documents_and_assets_are_delivered
    write 'data/Gallimaufry/Doc/style.css', 'body {}'
    write 'data/Gallimaufry/Doc/notes.txt', 'internal'
    write 'data/Gallimaufry/Doc/directory.html/index.html', 'x'
    cookies = login
    assert_match(/^Cache-Control: private/i, get('/Gallimaufry/Doc/style.css', cookies))
    assert_match(/^Cache-Control: no-store/i, get(DOC, cookies))
    %w[notes.txt directory.html missing.html].each do |file|
      assert_match(/^Status: 404/i, get("/Gallimaufry/Doc/#{file}", cookies), file)
    end
  end

  def test_bots_and_invalid_input_are_rejected
    assert_match(/^Status: 400/i, get('/Gallimaufry/registration?username=bot'))
    assert_match(/^Status: 400/i, get('/Gallimaufry/exchange?token=%FF'))
    assert_match(/^Status: 200/i, get('/Gallimaufry/registration?username'))
    assert_match(/^Status: 405/i, request('DELETE', '/Gallimaufry/registration'))
    assert_includes post('registration', user: '<b>nobody'), 'Please enter your email address'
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
    token = request_link
    register 'evil@example.org'
    code = otp_code('evil@example.org')
    assert_match(/^Status: 400/i, post('exchange', token:, user: 'evil@example.org', otp_code: code))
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

  def test_post_from_other_site_is_rejected
    body = { user: USER, __csrf_token: csrf_token }
    assert_match(/CSRF token invalid/,
                 request('POST', '/Gallimaufry/registration', body:, headers: { 'Sec-Fetch-Site' => 'cross-site' }))
    assert_match(%r{image/svg},
                 request('POST', '/Gallimaufry/registration', body:, headers: { 'Sec-Fetch-Site' => 'same-origin' }))
  end

  def test_init_keeps_existing_registrations
    register
    database.execute 'ALTER TABLE otp DROP COLUMN last_otp_at'
    2.times { init }
    assert_match(/^Status: 302/i, post('exchange', token: request_link, otp_code: otp_code))
  end

  def test_access_link_ignores_host_header_and_is_sent_to_listed_users_only
    request_link
    link = @last_mail[%r{https?://[^"]+/exchange}]
    assert_equal 'https://docs.example.com/Gallimaufry/exchange', link
    post 'access_request', user: 'evil@example.org', url: DOC
    assert_empty @mails
    assert_match(/^Status: 400/i, post('access_request', user: USER, url: '//evil.example.org/'))
  end

  def test_only_known_urls_are_answered
    write 'assets/css/style.css', 'body {}'
    write 'data/Other/index.html', 'other document'
    assert_includes get('/assets/css/style.css'), 'body {}'
    assert_match(/^Status: 404/i, get('/assets/../access.txt'))
    assert_match(/^Status: 404/i, get('/Other/index.html'))
    assert_match(%r{^Location: /Gallimaufry/\r$}, get('/Gallimaufry'))
  end

  def test_number_and_size_of_posts_are_limited
    assert_match(/^Status: 413/i, request('POST', '/Gallimaufry/registration', body: { user: 'x' * 1_100_000 }))
    results = Array.new(7) { request('POST', '/Gallimaufry/registration', body: { user: USER })[/\d+/] }
    assert_equal [*['400'] * 6, '429'], results
    assert_match(/^Status: 200/i, get('/Gallimaufry/registration'))
  end

  def test_log_does_not_contain_tokens
    get '/Gallimaufry/exchange?token=confidential'
    assert_includes server_log, 'GET /Gallimaufry/exchange 400'
    refute_includes server_log, 'confidential'
  end

  def test_errors_do_not_leak_internals
    get '/Gallimaufry/registration'
    File.write "#{@dir}/test.db", 'not a database'
    response = get '/Gallimaufry/registration'
    assert_includes response, 'Internal server error'
    refute_includes response, '.rb'
  end

  private

  def init
    assert system(@env, RbConfig.ruby, 'secure_access/init.rb', chdir: APP_DIR)
  end

  def database
    SQLite3::Database.new "#{@dir}/test.db"
  end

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

  def answer_with_svg(socket)
    nil until socket.gets == "\r\n"
    socket.write "HTTP/1.1 200 OK\r\nContent-Type: image/svg+xml\r\nConnection: close\r\n\r\n<svg/>"
    socket.close
  end

  # Started by the first request, so that tests can change @env before
  def port
    @port ||= begin
      @server = spawn @env, 'bundle', 'exec', 'puma', '--config', 'puma_config.rb',
                      chdir: APP_DIR, %i[out err] => "#{@dir}/server.log"
      sleep 0.05 until server_log =~ /Listening on .*:(\d+)$/ || Process.wait(@server, Process::WNOHANG)
      Integer(server_log[/Listening on .*:(\d+)$/, 1] || flunk(server_log))
    end
  end

  def server_log
    File.exist?("#{@dir}/server.log") ? File.read("#{@dir}/server.log") : ''
  end

  def stop_server
    return unless @port

    Process.kill 'TERM', @server
    Process.wait @server
  end

  # @return [String] Status, headers and body
  def request(method, uri, body: nil, cookies: '', headers: {})
    headers = { 'Host' => 'evil.example.org', 'Cookie' => cookies, **headers }
    request = Net::HTTPGenericRequest.new method, !body.nil?, true, uri, headers
    request.set_form_data body if body
    response = Net::HTTP.start('127.0.0.1', port) { |http| http.request request }
    lines = ["Status: #{response.code}", *response.each_capitalized.map { |name, value| "#{name}: #{value}" }]
    "#{lines.join "\r\n"}\r\n\r\n#{response.body}"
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
    database.get_first_value 'SELECT secret FROM otp WHERE user = ?', [user]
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
    assert_includes response, 'successful', server_log
  end

  def request_link
    response = post 'access_request', user: USER, url: DOC
    assert_includes response, 'Check your mails', server_log
    @last_mail = @mails.pop timeout: 5
    @last_mail[/token=([^"]+)"/, 1]
  end

  def login
    register
    response = post 'exchange', token: request_link, otp_code: otp_code
    assert_match(/^Location: #{DOC}/i, response, server_log)
    response[/^Set-Cookie: (sx_token=[^;]+)/i, 1]
  end
end
