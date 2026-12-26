"""Check catalog model IDs and all GLB data; composite models may be TSCN."""
import json
from pathlib import Path
import struct
import subprocess

ROOT = Path(__file__).resolve().parents[1]
ASSETS = ROOT / "wecook/assets"
# The upstream catalog includes these stages. Gameplay now uses WC_PEPPER_BURN.
RETIRED = {"F_GRAIN_RICE_BURN", "F_DOUGH_PASTA_BURN", "F_SWEEP_SHRIMP_BURN"}


def read_json(path):
    return json.loads(path.read_text(encoding="utf-8"))


def check_colors(path, stream):
    stream.seek(12)
    length, kind = struct.unpack("<I4s", stream.read(8))
    if kind != b"JSON":
        raise SystemExit(f"Missing glTF JSON chunk: {path}")
    materials = json.loads(stream.read(length))["materials"]
    colors = {
        tuple(m["pbrMetallicRoughness"].get("baseColorFactor", [1, 1, 1, 1]))
        for m in materials
    }
    minimum = 9 if path.stem.startswith("WC_CHEF") else 2
    if len(colors) < minimum:
        raise SystemExit(f"Lost glTF material colors in {path}")


def main():
    sources = ROOT / "docs/assets"
    food = read_json(sources / "food/data/meta/catalog.json")["items"]
    props = read_json(sources / "map/meta/props.json")
    originals = {"WC_PIZZA", "WC_CHEF_EMBER", "WC_CHEF_TIDE", "WC_MAP_DETAILS", "WC_PEDAL_BIN", "WC_WASH_STATION"} | {
        "WC_PEPPER_" + state for state in ("RAW", "CUT", "COOK", "BURN")
    }
    kitchen = {item["id"] for item in food} - RETIRED
    expected = kitchen | set(props) | originals
    files = sorted(ASSETS.rglob("*.glb"))
    index = read_json(ASSETS / "models.json")
    if expected != index.keys():
        raise SystemExit(f"Unmatched catalog model IDs: {expected ^ index.keys()}")
    # Internal reusable parts and directly loaded visual assets are not catalog IDs.
    # Every registered model must identify a canonical, present GLB or TSCN.
    for key, resource in index.items():
        if not resource.startswith("res://assets/"):
            raise SystemExit(f"Invalid model path: {key}: {resource}")
        path = ROOT / "wecook" / resource.removeprefix("res://")
        if path.stem != key or path.suffix not in {".glb", ".tscn"} or not path.is_file():
            raise SystemExit(f"Invalid or missing registered model: {key}: {resource}")
    if len({path.stem for path in files}) != len(files):
        raise SystemExit("Duplicate GLB model IDs")
    for path in files:
        with path.open("rb") as stream:
            if stream.read(4) != b"glTF":
                raise SystemExit(f"Missing GLB data, check Git LFS: {path}")
            if path.stem in originals:
                check_colors(path, stream)
    attrs = subprocess.check_output(
        ["git", "check-attr", "filter", "--", *(str(p.relative_to(ROOT)) for p in files)],
        cwd=ROOT, text=True,
    )
    if any(not line.endswith(": filter: lfs") for line in attrs.splitlines()):
        raise SystemExit("Some models are missing the Git LFS filter")
    print(f"{len(kitchen)} kitchen + {len(props)} map + {len(originals)} original models verified")


if __name__ == "__main__":
    main()
