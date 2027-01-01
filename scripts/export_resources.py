#!/usr/bin/env python3
"""Conservative release dependency closure; all source inventory stays intact."""
import argparse
import json
import os
from pathlib import Path
import re
import signal
import subprocess
import tempfile
from contextlib import contextmanager
TYPES = set(".tscn .tres .gd .gdshader .res .glb .gltf .svg .png .jpg .jpeg .webp .ogg .wav .mp3 .ttf .otf .po .gdextension .scn .material .theme .shader .obj .fbx .translation .atlastex".split())
TEXT = set(".gd .tscn .tres .gdshader .shader .gdextension .material .theme".split())
# Inventory libraries include reusable candidates not yet wired into the game.
# Keep their source files; export only actual reachable resources.
INVENTORY = ("assets/ingredients/", "assets/dishes/", "assets/cafe/",
             "assets/equipment/", "assets/food/", "assets/scenes/",
             "assets/furniture/", "assets/modules/")
LITERAL = re.compile(r'res://([^"\'\s<>]+)')
def make_closure(project: Path):
    files = {p.relative_to(project).as_posix() for p in project.rglob("*")
             if p.is_file() and not set(p.relative_to(project).parts) & {".godot", ".git", "tests", "drafts", "__pycache__"}
             and p.suffix.lower() in TYPES}
    roots = {p for p in files if not p.startswith(INVENTORY)}
    # Global GDScript classes can be used without a literal load path.
    for p in files - roots:
        if p.endswith(".gd") and re.search(r"(?m)^\s*class_name\s+\w+", (project / p).read_text(encoding="utf-8")):
            roots.add(p)
    pending = list(roots)
    if (project / "project.godot").is_file():
        pending.append("project.godot")
    fallback = False
    while pending:
        p = pending.pop()
        if Path(p).suffix not in TEXT and p != "project.godot":
            continue
        source = (project / p).read_text(encoding="utf-8", errors="replace")
        # Literal UID loads in code or settings may bypass path-based discovery.
        if (p.endswith(".gd") or p == "project.godot") and "uid://" in source:
            fallback = True
        for path in LITERAL.findall(source):
            if path in files and path not in roots:
                roots.add(path)
                pending.append(path)
            elif ((path.startswith(INVENTORY) or path in ("assets/", "assets")) and path not in files
                  or path == "assets/models.json"):
                fallback = True
        # A split string such as "res://" + "assets/cafe/" is not a literal URI.
        for prefix in INVENTORY:
            if prefix in source.replace("res://" + prefix, ""):
                fallback = True
    if fallback:
        roots.update(files)
    return sorted(roots), fallback

def release_preset(original, roots, fallback):
    if fallback:
        # Preserve the normal full export and include raw registry data if needed.
        return re.sub(r'include_filter="([^"]*)"', r'include_filter="\1,assets/models.json"', original)
    return original.replace('export_filter="all_resources"',
                            'export_filter="resources"\nexport_files=PackedStringArray(' +
                            ', '.join(json.dumps("res://" + p) for p in roots) + ')')

@contextmanager
def temporary_preset(path, data):
    lock = path.with_suffix(".cfg.release-lock")
    fd = os.open(lock, os.O_CREAT | os.O_EXCL | os.O_WRONLY, 0o600)
    os.close(fd)
    original = path.read_bytes()
    def atomic(content):
        with tempfile.NamedTemporaryFile(dir=path.parent, delete=False) as f:
            f.write(content)
        os.replace(f.name, path)
    try:
        atomic(data.encode())
        yield
    finally:
        atomic(original)
        lock.unlink()

def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--project", type=Path, default=Path(__file__).resolve().parents[1] / "wecook")
    parser.add_argument("--mode", choices=["debug", "release", "pack"], default="debug")
    parser.add_argument("--export", nargs=2, metavar=("PRESET", "OUTPUT"))
    parser.add_argument("--full-assets", action="store_true")
    args = parser.parse_args()
    project = args.project.resolve()
    roots, fallback = make_closure(project)
    fallback |= args.full_assets
    out = project.parent / "build/release"
    out.mkdir(parents=True, exist_ok=True)
    (out / "release_roots.json").write_text(json.dumps(roots, indent=2))
    preset = project / "export_presets.cfg"
    data = release_preset(preset.read_text(), roots, fallback)
    (out / "export_presets.generated.cfg").write_text(data)
    print(f"Release resource roots: {len(roots)}; full catalog fallback: {fallback}", flush=True)
    if args.export:
        if fallback and not args.full_assets:
            parser.error("Catalog fallback would include unused assets; make resource paths explicit or pass --full-assets intentionally.")
        def interrupted(*_):
            raise KeyboardInterrupt
        signal.signal(signal.SIGTERM, interrupted)
        export, output = args.export
        switch = {"debug":"--export-debug","release":"--export-release","pack":"--export-pack"}[args.mode]
        with temporary_preset(preset, data):
            subprocess.run(["godot","--headless","--path",str(project),switch,export,str(Path(output).resolve())], check=True)

if __name__ == "__main__":
    main()
