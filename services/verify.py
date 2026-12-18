"""Optional email verification relay for the local game. Python 3.10+."""
import json
import os
import re
import secrets
import smtplib
import ssl
import threading
import time
from email.message import EmailMessage
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer

ADDRESS = re.compile(r"[a-z0-9_+%-]+(?:\.[a-z0-9_+%-]+)*@(?:[a-z0-9](?:[a-z0-9-]{0,61}[a-z0-9])?\.)+[a-z]{2,63}", re.I)


def deliver(address, code):
    mail = EmailMessage()
    mail["From"] = os.environ["SMTP_FROM"]
    mail["To"] = address
    mail["Subject"] = "Your Funtasy Online verification code"
    mail.set_content(f"Enter {code} in the game within 10 minutes. If you didn't request a code, ignore this email.")
    with smtplib.SMTP_SSL(os.environ["SMTP_HOST"], int(os.getenv("SMTP_PORT", "465")),
                          timeout=9, context=ssl.create_default_context()) as relay:
        relay.login(os.environ["SMTP_USER"], os.environ["SMTP_PASSWORD"])
        relay.send_message(mail)


class Challenges:
    def __init__(self, send=deliver, clock=time.monotonic):
        self.send = send
        self.clock = clock
        self.lock = threading.Lock()
        self.pending = {}
        self.cooldown = {}

    def submit(self, route, data):
        if not isinstance(data, dict) or not all(isinstance(v, str) for v in data.values()):
            return 400, {}
        now = self.clock()
        with self.lock:
            self.pending = {k: v for k, v in self.pending.items() if v[0] > now}
            self.cooldown = {k: v for k, v in self.cooldown.items() if v > now}
            if route == "/check":
                token = data.get("challenge", "")
                record = self.pending.get(token)
                supplied = data.get("code", "")
                if record and supplied.isascii() and secrets.compare_digest(supplied, record[1]):
                    del self.pending[token]
                    return 200, {"verified": True}
                if record:
                    record[2] -= 1
                    if not record[2]:
                        del self.pending[token]
                return 400, {}
            address = data.get("email", "")
            if (route != "/send" or not address.isascii() or len(address) > 254 or
                    len(address.partition("@")[0]) > 64 or not ADDRESS.fullmatch(address)):
                return 400, {}
            if address.lower() in self.cooldown or len(self.cooldown) >= 12:
                return 429, {}
            self.cooldown[address.lower()] = now + 60
        code = f"{secrets.randbelow(1_000_000):06}"
        token = secrets.token_urlsafe(32)
        try:
            self.send(address, code)
        except (OSError, smtplib.SMTPException, KeyError, ValueError):
            return 503, {}
        with self.lock:
            self.pending[token] = [now + 600, code, 5]
        return 200, {"challenge": token}


class Handler(BaseHTTPRequestHandler):
    def log_message(self, *args):
        pass

    def do_POST(self):
        self.connection.settimeout(10)
        try:
            length = int(self.headers.get("Content-Length", 0))
            if not 0 < length <= 2048 or self.headers.get_content_type() != "application/json":
                raise ValueError
            status, result = self.server.codes.submit(self.path, json.loads(self.rfile.read(length)))
        except (OSError, ValueError, RecursionError):
            status, result = 400, {}
        encoded = json.dumps(result).encode()
        self.send_response(status)
        self.send_header("Content-Type", "application/json")
        self.send_header("Cache-Control", "no-store")
        self.send_header("Content-Length", str(len(encoded)))
        self.end_headers()
        self.wfile.write(encoded)


def server(port=8277, send=deliver):
    listener = ThreadingHTTPServer(("127.0.0.1", port), Handler)
    listener.codes = Challenges(send)
    return listener


if __name__ == "__main__":
    if not all(os.getenv(key) for key in ("SMTP_HOST", "SMTP_USER", "SMTP_PASSWORD", "SMTP_FROM")):
        raise SystemExit("Configure SMTP_HOST, SMTP_USER, SMTP_PASSWORD and SMTP_FROM before starting.")
    with server() as listener:
        listener.serve_forever()
