# Local static scenery batching
Only level 14's bounded Venice buildings, bridges and market areas, and level
21's static deck/harbor decorations opt in. Level 21 is split into 4 m
spatial cells. Every group shares its exact mesh, active opaque material,
cast-shadow settings, layers, GI mode, LOD bias and cull margin. MultiMesh
automatically bounds its actual instance transforms. No interactive nodes,
collision, scripted motion, skeletons, water shaders or transparent geometry
are merged. Source visual instances remain available and hidden, not deleted.

Project settings → wecook/performance/static_batching is auto, on or off.
Auto disables known software renderers, enables on real GPUs, and does not
imply a guaranteed frame-rate increase. For QA use
WECOOK_ENABLE_STATIC_BATCHING=1 or WECOOK_DISABLE_STATIC_BATCHING=1.

Actual local Godot 4.8 Compatibility rendering, 960×540, Mesa llvmpipe,
one process with two worker threads, 12 samples after warmup:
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
