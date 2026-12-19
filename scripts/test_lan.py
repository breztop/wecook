"""Exercise both LAN levels in two headless Godot processes with isolated saves."""
from pathlib import Path
import argparse
import os
import sys
import socket
import subprocess
import tempfile

ROOT = Path(__file__).resolve().parents[1]


def free_port():
    with socket.socket(socket.AF_INET, socket.SOCK_DGRAM) as sock:
        sock.bind(("127.0.0.1", 0))
        return sock.getsockname()[1]


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--weak", action="store_true", help="add 120ms RTT and 8%% packet loss")
    parser.add_argument("--online", action="store_true")
    parser.add_argument("--relay", action="store_true", help="online with only TURN candidates")
    parser.add_argument("--touch", action="store_true", help="test mobile camera and controls")
    parser.add_argument("--report", action="store_true", help="post test match diagnostics to the configured server")
    args = parser.parse_args()
    ports = set()
    while len(ports) < 4:
        ports.add(free_port())
    ports = list(ports)
    proxies = []
    with tempfile.TemporaryDirectory() as temp:
        peers = []
        try:
            if args.weak:
                for i in range(2):
                    proxies.append(subprocess.Popen([
                        sys.executable, str(ROOT / "deps/netlink/script/bench/net_emulate.py"),
                        "--listen", str(ports[i + 2]), "--forward", f"127.0.0.1:{ports[i]}",
                        "--rtt", "120", "--loss", "0.08", "--warmup", "0",
                    ]))
            for role in ("host", "guest"):
                offset = 2 if role == "guest" and args.weak else 0
                cmd = ["godot", "--headless", "--path", str(ROOT / "wecook"),
                       "--script", "res://tests/lan_flow.gd", "--", role, *map(str, ports[offset:offset + 2])]
                if args.report:
                    cmd.append("--report")
                if args.touch:
                    cmd.append("--touch")
                if args.online or args.relay:
                    cmd.append("--online")
                if args.relay:
                    cmd.append("--relay")
                env = dict(os.environ, XDG_DATA_HOME=str(Path(temp) / role))
                log = Path(temp) / f"{role}.log"
                with log.open("w") as out:
                    peers.append((subprocess.Popen(cmd, env=env, stdout=out, stderr=subprocess.STDOUT), log))
            failed = False
            for process, log in peers:
                code = process.wait(timeout=30)
                output = log.read_text()
                print(log.stem, output[:1500], output[1500:][-1500:])
                failed |= code != 0 or "ERROR:" in output or "LAN tests: 0 failures" not in output
            return int(failed)
        finally:
            for proxy in proxies:
                proxy.terminate()
                proxy.wait()
            for process, _ in peers:
                if process.poll() is None:
                    process.kill()
                    process.wait()


if __name__ == "__main__":
    raise SystemExit(main())
