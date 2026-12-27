"""Output boundary for offline Blender generators; never overwrite live game files."""
import os
from pathlib import Path

REPO = Path(__file__).resolve().parents[1]
GAME = (REPO / "wecook").resolve()
SOURCE_ASSETS = GAME / "assets"


def stage_root():
    root = Path(os.environ.get("WECOOK_ASSET_OUTPUT", REPO / "build/authoring/assets")).resolve()
    if root.is_relative_to(GAME) or GAME.is_relative_to(root):
        raise ValueError(f"Authoring output must not overlap the Godot project: {root}")
    return root


def destination(path):
    """Resolve the actual target, including symlinks, and constrain it to staging."""
    root = stage_root()
    target = Path(path).resolve()
    if not target.is_relative_to(root) or target.is_relative_to(GAME):
        raise ValueError(f"Authoring target must stay inside {root}: {target}")
    target.parent.mkdir(parents=True, exist_ok=True)
    return target
