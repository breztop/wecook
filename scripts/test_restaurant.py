"""Exercise real ENet restaurant parties with isolated saves."""
import argparse
import secrets
import string
import os
from pathlib import Path
import socket
import subprocess
import sys
import tempfile

ROOT = Path(__file__).resolve().parents[1]


def free_port():
    with socket.socket(socket.AF_INET, socket.SOCK_DGRAM) as udp:
        udp.bind(("127.0.0.1", 0))
        return str(udp.getsockname()[1])


def run(count, transport, chapter, weak=False, rtt=100, loss=.03, cook=False, hud=False):
    port = free_port()
    guest_port = free_port() if weak else port
    while weak and guest_port == port:
        guest_port = free_port()
    code = "".join(secrets.choice(string.ascii_uppercase) for _ in range(5))
    pin = str(secrets.randbelow(900000) + 100000)
    with tempfile.TemporaryDirectory() as tmp:
        peers = []
        proxy = None
        try:
            if weak:
                proxy = subprocess.Popen([sys.executable, str(ROOT / "deps/netlink/script/bench/net_emulate.py"),
                    "--listen", guest_port, "--forward", f"127.0.0.1:{port}",
                    "--rtt", str(rtt), "--loss", str(loss), "--warmup", "0"])
            for i in range(count):
                command = ["godot", "--headless", "--max-fps", "60", "--path", str(ROOT / "wecook"),
                           "--script", "res://tests/restaurant/party.gd", "--", str(i), str(count), guest_port if i else port, transport, code, pin, str(chapter)]
                if cook:
                    command.append("--cook")
                if hud:
                    command.append("--hud")
                log = Path(tmp) / f"{i}.log"
                env = dict(os.environ, XDG_DATA_HOME=str(Path(tmp) / str(i)))
                with log.open("w") as out:
                    peers.append((subprocess.Popen(command, env=env, stdout=out, stderr=out), log))
            failed = False
            results = []
            for process, log in peers:
                code = process.wait(timeout=(165 if chapter >= 8 else 110) if cook else 48)
                result = log.read_text()
                if cook:
                    results.append([line.split("MEAL RESULT ", 1)[1] for line in result.splitlines() if "MEAL RESULT " in line])
                    print("\n".join(line for line in result.splitlines() if "MEAL " in line), flush=True)
                if code or "ERROR:" in result or "PARTY OK" not in result:
                    failed = True
                    print(result[-3000:])
            if cook and (len(results) != 2 or len(results[0]) != 1 or results[0] != results[1]):
                print("Dish flow mismatch", results)
                failed = True
            if failed:
                raise SystemExit(1)
            print(count, "players OK", flush=True)
        finally:
            if proxy is not None:
                proxy.terminate()
                proxy.wait()
            for process, _ in peers:
                if process.poll() is None:
                    process.terminate()
                    process.wait()


if __name__ == "__main__":
    parser = argparse.ArgumentParser()
    parser.add_argument("--transport", choices=("lan","online","relay"), default="lan")
    parser.add_argument("--players", type=int, choices=(2,3,4))
    parser.add_argument("--chapter", type=int, choices=range(1,11), default=1)
    parser.add_argument("--weak", action="store_true")
    parser.add_argument("--rtt", type=int, default=100)
    parser.add_argument("--loss", type=float, default=.03)
    parser.add_argument("--cook", action="store_true", help="complete one real shared meal from the selected chapter")
    parser.add_argument("--hud", action="store_true", help="verify both peers use shared personal view settings without pausing")
    args = parser.parse_args()
    if (args.weak or args.cook or args.hud) and (args.players != 2 or args.transport != "lan"):
        parser.error("--weak, --cook and --hud require --players 2 --transport lan")
    for size in ([args.players] if args.players else (4, 3, 2)):
        run(size, args.transport, args.chapter, args.weak, args.rtt, args.loss, args.cook, args.hud)
