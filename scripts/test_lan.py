"""Exercise two LAN rounds in two headless Godot processes with isolated saves."""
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
    parser.add_argument("--rtt", type=int, default=120, help="simulated round trip in ms with --weak")
    parser.add_argument("--loss", type=float, default=0.08, help="packet loss fraction with --weak")
    parser.add_argument("--online", action="store_true")
    parser.add_argument("--relay", action="store_true", help="online with only TURN candidates")
    parser.add_argument("--touch", action="store_true", help="test mobile camera and controls")
    parser.add_argument("--stall", action="store_true", help="stall loading and both players' physics loops in separate rounds")
    first = parser.add_mutually_exclusive_group()
    first.add_argument("--switch-modes", action="store_true", help="switch between co-op and 1v1 in one party")
    first.add_argument("--versus", action="store_true", help="1v1 cooking, bell and rematch")
    first.add_argument("--full-duel", action="store_true", help="1v1 with a real-time 180-second round")
    first.add_argument("--lead", choices=("host", "guest"), help="play all orders in levels 1 and 2 with this player")
    first.add_argument("--finale", action="store_true", help="check guest interaction in level 10 instead of level 1")
    first.add_argument("--cook", action="store_true", help="guest prepares and serves fish sashimi before restart")
    parser.add_argument("--report", action="store_true", help="post test match diagnostics to the configured server")
    parser.add_argument("--second-only", action="store_true", help="run only the second kitchen with --lead")
    args = parser.parse_args()
    duel = args.versus or args.full_duel
    if (duel or args.switch_modes) and (args.stall or args.report):
        parser.error("The duel and switch tests do not use uploads or stalls")
    flow = "party_flow" if args.switch_modes else "versus_flow" if duel else "lan_flow"
    if args.second_only and not args.lead:
        parser.error("--second-only requires --lead")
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
                        "--rtt", str(args.rtt), "--loss", str(args.loss), "--warmup", "0",
                    ]))
            for role in ("host", "guest"):
                offset = 2 if role == "guest" and args.weak else 0
                cmd = ["godot", "--headless", "--path", str(ROOT / "wecook"),
                       "--script", f"res://tests/{flow}.gd", "--", role, *map(str, ports[offset:offset + 2])]
                if duel or args.lead:
                    cmd[1:1] = ["--max-fps", "60"]
                if args.full_duel:
                    cmd.append("--full-duel")
                if args.lead:
                    cmd.extend(["--lead", args.lead])
                if args.second_only:
                    cmd.append("--second-only")
                if args.finale:
                    cmd.append("--finale")
                if args.cook:
                    cmd.append("--cook")
                if args.report:
                    cmd.append("--report")
                if args.touch:
                    cmd.append("--touch")
                if args.stall:
                    cmd.append("--stall")
                if args.online or args.relay:
                    cmd.append("--online")
                if args.relay:
                    cmd.append("--relay")
                env = dict(os.environ, XDG_DATA_HOME=str(Path(temp) / role))
                log = Path(temp) / f"{role}.log"
                with log.open("w") as out:
                    peers.append((subprocess.Popen(cmd, env=env, stdout=out, stderr=subprocess.STDOUT), log))
            failed = False
            uploaded = []
            timeout = 410 if args.lead else 86 if args.cook else 67
            for process, log in peers:
                code = process.wait(timeout=245 if args.full_duel else timeout)
                output = log.read_text()
                # Room lifecycle events can push a failure into the middle of
                # the log. Keep each event intact for diagnostics.
                print(log.stem, output)
                if args.report:
                    uploaded.append({line.split()[1] for line in output.splitlines()
                                     if line.startswith("REPORT ") and line.endswith(" true")})
                failed |= code != 0 or "ERROR:" in output or "LAN tests: 0 failures" not in output
            if args.report and (len(uploaded[0]) != (1 if args.second_only else 2) or uploaded[0] != uploaded[1]):
                print("Expected matching host/guest report IDs:", uploaded)
                failed = True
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
