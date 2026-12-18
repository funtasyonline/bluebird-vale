# Verification for local accounts

Use **Create an account** with an account name, a game-only password and an email address. The email field becomes the six-digit code field after the server accepts the request. Codes expire in ten minutes, allow five attempts and work once. The relay has an address cooldown and a global send cap. The game sends just the email address, followed by an opaque challenge ID and the code. The password stays on the computer.

**Local mode** is the default when `FUNTASY_VERIFY_URL` is unset. The game checks address syntax, labels the email unverified and creates a local account. Existing 48-byte accounts continue to work unchanged. New records append a one-byte verification flag and a salted address fingerprint. Account files are local saves and do not provide server authentication or password recovery.

**Mail delivery** requires a Python 3.10+ service host. Set `SMTP_HOST`, `SMTP_USER`, `SMTP_PASSWORD` and `SMTP_FROM` there, outside the game and repository. The optional `SMTP_PORT` defaults to 465 for SMTP over TLS. Run `python services/verify.py`. It listens on loopback port 8277. For remote clients, put it behind an HTTPS reverse proxy with request limits and set the game environment variable `FUNTASY_VERIFY_URL` to the proxy base URL. For same-machine testing use `http://127.0.0.1:8277`. A configured client requires a successful check before creating an account, even when the mail server is unavailable.

Run `python services/test_verify.py` for the challenge tests. Run `python services/check_client.py /path/to/godot` to test the full game form using a temporary local inbox with no SMTP connection.
