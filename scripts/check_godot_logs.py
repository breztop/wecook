#!/usr/bin/env python3
"""Check actual Godot output; a zero process exit is not a test pass."""
import argparse
from pathlib import Path
import re
import subprocess
import sys

ANSI = re.compile(r"\x1b\[[0-?]*[ -/]*[@-~]")
SCRIPT = re.compile(r"^\s*SCRIPT ERROR:\s*(.*)")
ERROR = re.compile(r"^\s*ERROR:\s*(.*)")
WARNING = re.compile(r"^\s*WARNING:\s*(.*)")


def inspect(output, required=(), allowed_errors=()):
    clean = ANSI.sub("", output)
    script, errors, accepted, warnings = [], [], [], []
    for n, line in enumerate(clean.splitlines(), 1):
        if match := SCRIPT.match(line):
            script.append((n, match[1]))
        elif match := ERROR.match(line):
            category = accepted if match[1] in allowed_errors else errors
            category.append((n, match[1]))
        elif match := WARNING.match(line):
            warnings.append((n, match[1]))
    missing = [marker for marker in required if marker not in clean]
    return script, errors, accepted, warnings, missing


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--log", required=True, type=Path,
                        help="existing combined stdout/stderr log, or output path in command mode")
    parser.add_argument("--require", action="append", default=[],
                        help="literal expected final result marker; repeat when needed")
    parser.add_argument("--allow-error", action="append", default=[],
                        help="exact previously reviewed non-script ERROR message; never exempts SCRIPT ERROR")
    parser.add_argument("command", nargs=argparse.REMAINDER,
                        help="optional: -- godot ...; records combined output and checks exit status")
    args = parser.parse_args()
    command = args.command
    if command and command[0] == "--":
        command = command[1:]
    status = None
    if command:
        args.log.parent.mkdir(parents=True, exist_ok=True)
        with args.log.open("wb") as log:
            status = subprocess.run(command, stdout=log, stderr=subprocess.STDOUT).returncode
    try:
        raw = args.log.read_text(encoding="utf-8", errors="replace")
    except OSError as exc:
        print(f"{args.log}: cannot read log: {exc}", file=sys.stderr)
        return 1
    script, errors, accepted, warnings, missing = inspect(raw, args.require, args.allow_error)
    print(f"{args.log}: process_exit={status if status is not None else 'not_observed'} "
          f"script_errors={len(script)} errors={len(errors)} reviewed_errors={len(accepted)} "
          f"warnings={len(warnings)} missing_markers={len(missing)}")
    for label, entries in (("SCRIPT ERROR", script), ("ERROR", errors),
                           ("REVIEWED ERROR", accepted), ("WARNING", warnings)):
        # Keep every unique message and count; full traceback is in the actual log.
        counts = {}
        for line, message in entries:
            if message not in counts:
                counts[message] = [line, 0]
            counts[message][1] += 1
        for message, (line, count) in counts.items():
            print(f"  {label} x{count} (first line {line}): {message}")
    for marker in missing:
        print(f"  MISSING: {marker}")
    return int(status not in (None, 0) or not raw.strip() or bool(script or errors or missing))


if __name__ == "__main__":
    raise SystemExit(main())
