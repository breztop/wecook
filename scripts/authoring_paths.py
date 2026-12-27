"""Output boundary for offline Blender generators; never overwrite live game files."""
import os
from pathlib import Path

REPO = Path(__file__).resolve().parents[1]
GAME = (REPO / "wecook").resolve()
SOURCE_ASSETS = GAME / "assets"


def _output_root(env, default):
    root = Path(os.environ.get(env, REPO / default)).resolve()
    if root.is_relative_to(GAME) or GAME.is_relative_to(root):
        raise ValueError(f"Authoring output must not overlap the Godot project: {root}")
    return root


def stage_root():
    return _output_root("WECOOK_ASSET_OUTPUT", "build/authoring/assets")


def scene_root():
    return _output_root("WECOOK_SCENE_OUTPUT", "build/authoring/scenes")


def destination(path, root=None):
    """Resolve the actual target, including symlinks, and constrain it to staging."""
    root = stage_root() if root is None else Path(root).resolve()
    if root.is_relative_to(GAME) or GAME.is_relative_to(root):
        raise ValueError(f"Authoring output must not overlap Godot project: {root}")
    target = Path(path).resolve()
    if not target.is_relative_to(root) or target.is_relative_to(GAME):
        raise ValueError(f"Authoring target must stay inside {root}: {target}")
    target.parent.mkdir(parents=True, exist_ok=True)
    return target
