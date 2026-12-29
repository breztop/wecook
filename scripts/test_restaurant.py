"""Exercise real ENet restaurant parties with isolated saves."""
import argparse
import secrets
import string
import os
from pathlib import Path
import socket
import subprocess
import tempfile

ROOT = Path(__file__).resolve().parents[1]


def run(count, transport, chapter):
    with socket.socket(socket.AF_INET, socket.SOCK_DGRAM) as udp:
        udp.bind(("127.0.0.1", 0))
        port = str(udp.getsockname()[1])
    code = "".join(secrets.choice(string.ascii_uppercase) for _ in range(5))
    pin = str(secrets.randbelow(900000) + 100000)
    with tempfile.TemporaryDirectory() as tmp:
        peers = []
        try:
            for i in range(count):
                command = ["godot", "--headless", "--path", str(ROOT / "wecook"),
                           "--script", "res://tests/restaurant/party.gd", "--", str(i), str(count), port, transport, code, pin, str(chapter)]
                log = Path(tmp) / f"{i}.log"
                env = dict(os.environ, XDG_DATA_HOME=str(Path(tmp) / str(i)))
                with log.open("w") as out:
                    peers.append((subprocess.Popen(command, env=env, stdout=out, stderr=out), log))
            failed = False
            for process, log in peers:
                code = process.wait(timeout=48)
                result = log.read_text()
                if code or "ERROR:" in result or "PARTY OK" not in result:
                    failed = True
                    print(result[-3000:])
            if failed:
                raise SystemExit(1)
            print(count, "players OK", flush=True)
        finally:
            for process, _ in peers:
                if process.poll() is None:
                    process.terminate()
                    process.wait()


if __name__ == "__main__":
    parser = argparse.ArgumentParser()
    parser.add_argument("--transport", choices=("lan","online","relay"), default="lan")
    parser.add_argument("--players", type=int, choices=(2,3,4))
    parser.add_argument("--chapter", type=int, choices=range(1,7), default=1)
    args = parser.parse_args()
    for size in ([args.players] if args.players else (4, 3, 2)):
        run(size, args.transport, args.chapter)
