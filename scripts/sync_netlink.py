#!/usr/bin/env python3
"""Install the NetLink addon from the dependency working tree."""

from pathlib import Path
from shutil import copytree, ignore_patterns
from tempfile import TemporaryDirectory


ROOT = Path(__file__).resolve().parent.parent
SOURCE = ROOT / "deps" / "netlink" / "addons" / "netlink"
TARGET = ROOT / "wecook" / "addons" / "netlink"
GENERATED_MARKER = ".wecook-generated"


def main() -> None:
    if not (SOURCE / "plugin.cfg").is_file():
        raise SystemExit("NetLink is missing. Run: git submodule update --init -- deps/netlink")

    build = ROOT / "build"
    build.mkdir(exist_ok=True)
    TARGET.parent.mkdir(parents=True, exist_ok=True)
    with TemporaryDirectory(prefix="netlink-sync-", dir=build) as directory:
        staged = Path(directory) / "netlink"
        previous = Path(directory) / "previous"
        copytree(SOURCE, staged, ignore=ignore_patterns(".git", ".godot"))
        (staged / GENERATED_MARKER).touch()

        if TARGET.is_symlink():
            TARGET.rename(previous)
        elif TARGET.exists():
            if not (TARGET / GENERATED_MARKER).is_file():
                raise SystemExit(f"Move the existing addon before synchronizing: {TARGET}")
            TARGET.rename(previous)

        try:
            staged.rename(TARGET)
        except OSError:
            if (previous.exists() or previous.is_symlink()) and not (TARGET.exists() or TARGET.is_symlink()):
                previous.rename(TARGET)
            raise

    print(f"NetLink synchronized to {TARGET.relative_to(ROOT)}")


if __name__ == "__main__":
    main()
