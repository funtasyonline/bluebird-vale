"""Start a temporary local test inbox and run the Godot signup screen."""
import os
from pathlib import Path
import subprocess
import sys
from tempfile import TemporaryDirectory
from threading import Thread

from verify import server


def main(executable):
    with TemporaryDirectory() as folder:
        dest = Path(folder) / "inbox"

        def inbox(address, code):
            assert address == "rose@example.invalid"
            dest.write_text(code, encoding="ascii")

        with server(0, inbox) as relay:
            Thread(target=relay.serve_forever, daemon=True).start()
            try:
                env = dict(os.environ, FUNTASY_TEST_INBOX=str(dest),
                           FUNTASY_VERIFY_URL=f"http://127.0.0.1:{relay.server_port}")
                result = subprocess.run([executable, "--headless", "--fixed-fps", "60", "--script",
                                         "res://tests/verification.gd"], env=env, timeout=75,
                                        cwd=Path(__file__).resolve().parents[1], capture_output=True,
                                        text=True, encoding="utf-8")
                print(result.stdout, result.stderr)
                return result.returncode or int("ERROR:" in result.stderr)
            finally:
                relay.shutdown()


if __name__ == "__main__":
    raise SystemExit(main(sys.argv[1]))
