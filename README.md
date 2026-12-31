# LittleWeb

LittleWeb shows AsciiDoc documents in the browser, but only to people who are allowed to read them. It is a small web application in Ruby, written without a web framework, so that you can read all of it: routing, filters, controllers, tokens and one-time passwords.

It is meant as an example to learn from. Before you put it on the internet, read [Limits](#limits).

## Start it

You need `make`, [Podman](https://podman.io) and `podman-compose`. On a Mac:

```bash
brew install podman podman-compose
podman machine init
podman machine start
```

LittleWeb looks for documents in the directory `Gallimaufry`, next to this repository. Run these commands in the repository to create a first document and allow `example.com` to read it:

```bash
mkdir -p db ../Gallimaufry/hello ../asciiblog/content/assets
echo '= Hello' > ../Gallimaufry/hello/hello.adoc
echo '/Gallimaufry/hello:example.com' >> db/secure_access.txt
make run
```

Then open the document:

1. Register `me@example.com` at <http://localhost:8080/Gallimaufry/registration>. Scan the QR code with an authenticator app and enter the code it shows.
2. Open <http://localhost:8080/Gallimaufry/hello/hello.adoc>. You are not logged in, so LittleWeb asks for your email address.
3. Open the email at <http://localhost:8025>. No email leaves your computer, [Mailpit](https://mailpit.axllent.org) catches them all.
4. Follow the link and enter a code from your app. A code that has already logged you in does not work again.

| Command      | What it does                                                    |
|--------------|-----------------------------------------------------------------|
| `make build` | build the image                                                 |
| `make test`  | run the tests in a container                                    |
| `make lint`  | check the code style with RuboCop                               |
| `make run`   | start everything in the background                              |
| `make stop`  | stop everything and delete the containers                       |
| `make clean` | stop, and delete the image too. The database in `db/` stays.    |

## Who can read what

`db/secure_access.txt` has one entry per line, `<url>:<user>`:

```text
/Gallimaufry/hello:example.com
/Gallimaufry/plans/2027.adoc:ralf@example.com
```

The URL is a document, or a directory with everything below it. The user is an email address, or a domain. Without an entry, nobody has access. LittleWeb reads the file on every request, so a change works at once.

## The way of a request

```text
Browser
  |
Puma               src/puma_config.rb
  |
RequestLog         src/config.ru puts these two in front of the application
RateLimit
  |
SecureAccess.call  src/secure_access/secure_access.rb
  |
  |  1. RoutingFilter         Is the URL valid, and which controller answers it?
  |  2. HoneypotFilter        Did a bot fill in the hidden field?
  |  3. CsrfTokenFilter       Does a POST come from one of our own forms?
  |  4. AuthenticationFilter  Who is it?
  |  5. AuthorizationFilter   May this user read this URL?
  |
Controller         src/secure_access/controller/
```

The first filter that writes a response ends the request. The controller runs only if no filter has answered.

`src/secure_access/routes.rb` is the only place that says which URLs are public. Every URL that is not listed there is a protected document. If somebody forgets an entry, a page is locked and not open.

## Logging in

Logging in takes two proofs, and each has its own signed token:

1. The email proves that you can read the mailbox. Its link contains a `link` token.
2. The code from the app proves that you have the registered device. Only then does the browser get a `session` token as a cookie.

A `link` token is never accepted as a `session` token. Both are valid for two hours. See `src/authentication/sx_token.rb` and `src/authentication/totp.rb`.

## Where to find what

| Directory            | Content                                                      |
|----------------------|--------------------------------------------------------------|
| `src/http/`          | request, response, CSRF token, rate limit, log               |
| `src/authentication/` | signed tokens and one-time passwords                         |
| `src/crypto/`        | signature                                                    |
| `src/database/`      | access to SQLite                                             |
| `src/doc_renderer/`  | AsciiDoc to HTML, diagrams come from Kroki |
| `src/secure_access/` | the application: routes, filters, controllers, views         |
| `src/test/`          | tests, a good place to see which attacks are stopped         |

All settings are environment variables with a default. `src/config.rb` lists them, `compose.yaml` sets them.

## Limits

- The registration does not check the mailbox. Whoever registers an email address first owns its one-time passwords. To log in, they still need the email.
- The application runs as root inside its container.
- There is no HTTPS. Put a server in front of it that adds HTTPS, and set `GM_PUBLIC_URL` to the `https://` address.
- Documents are trusted: Asciidoctor runs in its `unsafe` mode, so only let people write documents whom you would let run code.
