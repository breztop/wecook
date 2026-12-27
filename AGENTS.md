# WeCook Workspace Collaboration Conventions

## Project Boundaries
- Use [docs/README.md](docs/README.md) to locate relevant material. Read only needed sections with `python3 scripts/doc.py FILE "HEADING"` or use `--row ID` for tables. Confirm run commands in the root [README](README.md). The Godot project root is `wecook/`, and all `res://` paths resolve from there.
- Project descriptions, reference tables, and model acceptance materials go in `docs/`; original delivery packages go in `backup/`; build outputs go in `build/`.
- Rules, recipes, and scoring live in `wecook/kitchen/rules/`, 3D interaction in `wecook/kitchen/world/`, and level configuration in `wecook/levels/`. Page transitions are managed by `wecook/game/`, and the UI uses the organized display data in `wecook/ui/`.

- For food changes, locate the Item ID and transition in `kitchen/rules/kitchen_food_catalog.gd`, pure processing in `kitchen_food_rules.gd`, and visual paths in `kitchen/world/food_visual_catalog.gd` (all relative to the Godot root). Order scheduling is in `kitchen_order_state.gd`. Read the relevant symbols rather than every module. Preserve the `KitchenState` public boundary and existing numeric IDs; do not change unrelated network or UI scripts.

## Asset Maintenance
- When moving scenes, resources, or scripts, check `project.godot`, external references in scenes and resources, script preloads, and test references at the same time. If a resource already has a `.uid`, move it together with the file.
- GLB files in `wecook/assets/` use the asset ID as the filename. The current level rules are in `wecook/levels/`. Historical reference theme and dish mappings are in `docs/data/reference_theme_assets.csv`, `reference_base_levels.csv` and `reference_dlc_levels.csv`; they are not runtime configuration. The actual map-model inventory is `docs/data/wecook_map_models.csv`. Before committing, confirm that `git check-attr filter -- <GLB path>` shows `lfs`. Godot cache and auto-generated `*.glb.import` files are ignored by Git.
- When updating models, record the source and replacement in [Asset Materials](docs/assets/README.md). Source files, metadata, and preview images go outside the project. When integrating characters and workstations, refer to the anchor and collision conventions in the [Level Integration Guide](docs/level_integration.md#模型和联机接入).

## NetLink Integration Testing
- The plugin source is in `deps/netlink/addons/netlink/`. Run `python3 scripts/sync_netlink.py` to sync the current source to `wecook/addons/netlink/`; the generated directory is ignored by Git.
- Validate plugin changes with NetLink's built-in tests, and run the relevant WeCook flow tests at the same time. When delivering a dependency update, first commit and push the plugin to a remote the team can pull from, then update WeCook's submodule pointer.

## Verification and Delivery
- After adjusting directories, scenes, or rules, run the rule and level flow tests as described in the README. If asset paths or GLBs change, additionally verify Godot import and homepage startup.
- For changes to outer directories, update the documentation index and affected relative links accordingly. When delivering, state the verification results and any environment limitations.
