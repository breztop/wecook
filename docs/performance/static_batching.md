# Local static scenery batching

Levels 01–27 opt in through `kitchen_scenery.gd` and the scripts for their
moving props. The existing Venice and harbor batches remain in place.
Keep rigid parts on their moving parent and split long scenery into spatial
cells for culling. The generic batcher groups only identical meshes with
matching opaque material, shadows, layers, GI mode, LOD bias and cull margin.
It hides the original meshes and skips scripted children, animated rigs,
collision bodies and translucent surfaces.

Small decorative props in selected regions, rope loops, track fasteners
and road paint can omit shadow casting. The mine cart signals update when
their display state changes. Gates, collisions and travel still follow the
shift clock. In seafood rooms, each kitchen builds its own crab or lobster
template when needed. Only the rigid sediment is instanced. Each animal
retains its independent rig. The shared food scene cache stays unchanged,
including when moving directly from level 27 to 28.

Project settings → wecook/performance/static_batching is auto, on or off.
Auto disables known software renderers, enables on real GPUs, and does not
imply a guaranteed frame-rate increase. For QA use
WECOOK_ENABLE_STATIC_BATCHING=1 or WECOOK_DISABLE_STATIC_BATCHING=1.

## Opening views for levels 01–27

The comparison uses commit `25a0476` as the baseline. Both builds used
Godot 4.8 Compatibility at 960×540 on Mesa llvmpipe with batching forced
on. Start a two-player shift, freeze the kitchen, select each player view
and sample the second rendered frame without the HUD. Across 54 opening
views, draw calls fell from 65,254 to 57,370 (12.1%) and primitives from
10,150,526 to 9,367,043 (7.7%). The additional level 15 south stop at
12 seconds and level 28 controls are excluded from these totals.

| Level and view | Draw calls before → after | Primitives before → after |
|---|---:|---:|
| 07 P2 | 796 → 722 | 155300 → 124628 |
| 14 P2 | 1878 → 1309 | 182210 → 142096 |
| 15 P2 south | 1451 → 1046 | 193024 → 184084 |
| 16 P2 | 418 → 401 | 347420 → 336992 |
| 21 P2 | 1659 → 1316 | 200114 → 153630 |
| 27 P2 | 1784 → 1183 | 248958 → 204494 |
| 28 P1 control | 1906 → 1906 | 141677 → 141677 |
| 28 P2 control | 2112 → 2112 | 138123 → 138123 |

The largest per-view mean absolute RGB channel difference was 0.425/255.
These counters measure render workload. Android frame times still need
device measurements. Run `res://tests/kitchen_scenery_test.gd` with batching
enabled and disabled to check cart operation and kitchen isolation. Use
a graphics driver for MultiMesh transform verification.

## Earlier Venice and harbor measurements

The original Godot 4.8 Compatibility test at 960×540 used Mesa llvmpipe,
one process with two worker threads and 12 samples after warmup.

| Level | Draw calls before → after | Primitives before → after | Median frame ms |
|---|---:|---:|---:|
| 14 | 10807 → 6517 (−39.7%) | 644836 → 644836 | 846.087 → 958.715 |
| 21 | 3204 → 2508 (−21.7%) | 226390 → 226390 | 393.353 → 598.198 |

Level 14: only 120 of 518400 pixels differ; mean absolute RGB channel error
0.00108/255. Level 21 static deck interior (59976 pixels) MAE 0.001017,
background (45410) MAE 0.000257; neither has pixels differing by >8. Station
row (23782 pixels) is exactly identical. Dynamic water shader time changes
between captures. These are software results, not Android GPU benchmarks;
because software frame time regressed, auto excludes software adapters.

LOD audit: all 88 map GLB import configurations already generate mesh LOD.
No safe additional material reduction of at least 1 MB was found; preserve
existing detail and LOD. Do not force lower quality merely to reduce file size.
