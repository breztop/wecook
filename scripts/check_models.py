"""Check the GLB index against the source catalogs and the working tree."""
import json
from pathlib import Path
import subprocess

ROOT = Path(__file__).resolve().parents[1]
ASSETS = ROOT / "wecook/assets"


def read_json(path):
    return json.loads(path.read_text(encoding="utf-8"))


def main():
    sources = ROOT / "docs/assets"
    food = read_json(sources / "food/data/meta/catalog.json")["items"]
    props = read_json(sources / "map/meta/props.json")
    originals = {"WC_CHEF_EMBER", "WC_CHEF_TIDE"} | {
        "WC_PEPPER_" + state for state in ("RAW", "CUT", "COOK", "BURN")
    }
    expected = {item["id"] for item in food} | set(props) | originals
    files = sorted(ASSETS.rglob("*.glb"))
    index = {p.stem: "res://" + p.relative_to(ROOT / "wecook").as_posix() for p in files}
    if len(index) != len(files) or expected != index.keys():
        raise SystemExit(f"Duplicate or unmatched model IDs: {expected ^ index.keys()}")
    if index != read_json(ASSETS / "models.json"):
        raise SystemExit("Update wecook/assets/models.json to match model paths")
    for path in files:
        with path.open("rb") as stream:
            if stream.read(4) != b"glTF":
                raise SystemExit(f"Missing GLB data, check Git LFS: {path}")
    attrs = subprocess.check_output(
        ["git", "check-attr", "filter", "--", *(str(p.relative_to(ROOT)) for p in files)],
        cwd=ROOT, text=True,
    )
    if any(not line.endswith(": filter: lfs") for line in attrs.splitlines()):
        raise SystemExit("Some models are missing the Git LFS filter")
    print(f"{len(food)} kitchen + {len(props)} map + {len(originals)} original models verified")


if __name__ == "__main__":
    main()
