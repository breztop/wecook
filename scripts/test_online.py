#!/usr/bin/env python3
"""Run the WeCook online smoke test in separate Godot processes."""

import argparse
import os
import re
import subprocess
import time
from pathlib import Path
from tempfile import TemporaryDirectory


ROOT = Path(__file__).resolve().parent.parent


def wait_for_invite(host, log):
    deadline = time.monotonic() + 12
    while host.poll() is None and time.monotonic() < deadline:
        if log.exists():
            match = re.search(r"^INVITE ([A-Z2-9]+)$", log.read_text(encoding="utf-8", errors="replace"), re.M)
            if match:
                return match[1]
        time.sleep(0.05)
    raise RuntimeError("Host did not receive an invite code.")


def run(godot, players, port, signal_url, directory, mismatch):
    processes = []
    logs = []
    env = os.environ.copy()
    if signal_url:
        env["WECOOK_SIGNAL_URL"] = signal_url
    if mismatch:
        env["WECOOK_TEST_MISMATCH"] = "1"

    def launch(role, instance, invite=""):
        log = directory / f"{players}-{role}-{instance}.log"
        args = [
            godot, "--headless", "--path", str(ROOT / "wecook"),
            "--log-file", str(log), "--script", "res://tests/online_flow.gd", "--",
            role, str(players), str(port), str(instance),
        ]
        if signal_url:
            args += ["public", invite]
        with log.with_suffix(".out").open("w", encoding="utf-8") as output:
            process = subprocess.Popen(args, env=env, stdout=output, stderr=subprocess.STDOUT)
        processes.append(process)
        logs.append(log.with_suffix(".out"))
        return process, log

    try:
        host, host_log = launch("host", 1)
        invite = wait_for_invite(host, host_log) if signal_url else ""
        for instance in range(2, players + 1):
            launch("guest", instance, invite)
        deadline = time.monotonic() + 40
        for process in processes:
            process.wait(timeout=max(0.1, deadline - time.monotonic()))
        for process, log in zip(processes, logs):
            output = log.read_text(encoding="utf-8", errors="replace")
            if process.returncode or "online flow passed" not in output or "SCRIPT ERROR:" in output:
                raise RuntimeError(f"{log.name} did not pass.")
        transport = "WebRTC invite" if signal_url else "ENet"
        scenario = "level compatibility" if mismatch else "match flow"
        print(f"{players} players passed ({transport}, {scenario}).")
    except (RuntimeError, subprocess.TimeoutExpired):
        for log in logs:
            print(f"\n{log.name}\n{log.read_text(encoding='utf-8', errors='replace')[-3200:]}")
        raise
    finally:
        for process in processes:
            if process.poll() is None:
                process.kill()
                process.wait()


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--godot", default="godot")
    parser.add_argument("--players", type=int, choices=(2, 3, 4), nargs="+", default=[2, 3, 4])
    parser.add_argument("--port", type=int, default=17790)
    parser.add_argument("--signal-url", default="")
    parser.add_argument("--mismatch", action="store_true", help="Check that an incompatible level blocks play.")
    args = parser.parse_args()
    build = ROOT / "build"
    build.mkdir(exist_ok=True)
    with TemporaryDirectory(prefix="wecook-online-", dir=build) as temporary:
        for players in args.players:
            run(args.godot, players, args.port + players, args.signal_url, Path(temporary), args.mismatch)


if __name__ == "__main__":
    main()
