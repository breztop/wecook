#!/usr/bin/env python3
"""Export literal source references to the canonical decoration catalog.

World use is the static scene/resource dependency closure, NOT runtime counts.
GDScript/dynamic path references are reported separately, never expanded into
every level merely because they share a script.
"""
import argparse
import csv
import io
import re
from collections import defaultdict
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
GAME = ROOT / "wecook"
DATA = ROOT / "docs/data"
CATALOG = DATA / "wecook_map_models.csv"
WORLDS = DATA / "wecook_world_levels.csv"
OUTPUT = DATA / "wecook_decoration_references.csv"
PATH = re.compile(r'["\'](res://[^"\'\r\n]+)["\']')
STATIC = {".tscn", ".tres"}
SOURCE = STATIC | {".gd", ".gdshader", ".gdshaderinc"}


def build() -> str:
    with CATALOG.open(encoding="utf-8-sig", newline="") as f:
        assets = [row["Godot资源路径"] for row in csv.DictReader(f)]
    if len(assets) != len(set(assets)):
        raise ValueError("duplicate canonical decoration paths")
    for path in assets:
        if not path.startswith("res://") or not (GAME / path[6:]).is_file():
            raise ValueError(f"missing indexed asset: {path}")
    direct = defaultdict(set)
    static = {}
    # Only production source; no .godot, tests, or generated cache.
    for base in (GAME / p for p in ("assets", "levels", "modes", "ui", "kitchen", "game")):
        for file in sorted(base.rglob("*")):
            if file.suffix not in SOURCE or not file.is_file():
                continue
            source = "res://" + file.relative_to(GAME).as_posix()
            paths = set(PATH.findall(file.read_text(encoding="utf-8-sig")))
            for target in paths:
                direct[target].add(source)
            if file.suffix in STATIC:
                static[source] = paths

    def closure(path: str) -> set[str]:
        seen = set()
        queue = [path]
        while queue:
            source = queue.pop()
            if source in seen:
                continue
            seen.add(source)
            queue.extend(static.get(source, ()))
        return seen

    usage = defaultdict(list)
    with WORLDS.open(encoding="utf-8-sig", newline="") as f:
        for row in csv.DictReader(f):
            scene = row["scene_path"]
            if scene not in static:
                raise ValueError(f"missing world scene: {scene}")
            for resource in closure(scene):
                usage[resource].append(int(row["world_number"]))
    out = io.StringIO(newline="")
    writer = csv.writer(out, lineterminator="\n")
    writer.writerow(("Godot资源路径", "直接引用数", "直接引用源码路径",
                     "静态场景闭包世界编号"))
    for asset in assets:
        refs = sorted(direct[asset])
        writer.writerow((asset, len(refs), ";".join(refs),
                         ";".join(map(str, sorted(set(usage[asset]))))))
    return out.getvalue()


def main() -> None:
    p = argparse.ArgumentParser(description=__doc__)
    p.add_argument("--check", action="store_true", help="fail if derived index stale")
    args = p.parse_args()
    result = build()
    if args.check:
        if not OUTPUT.exists() or OUTPUT.read_text(encoding="utf-8-sig") != result:
            raise SystemExit("decoration references stale: regenerate without --check")
    else:
        OUTPUT.write_text(result, encoding="utf-8-sig", newline="")
    print(f"{len(result.splitlines()) - 1} indexed decoration paths validated")


if __name__ == "__main__":
    main()
