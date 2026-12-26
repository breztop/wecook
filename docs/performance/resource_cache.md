# Runtime scene cache and release selection
Food and finished-dish paths use lazy scene caching and per-kitchen recipe
closure instead of eagerly preloading all item meshes at application startup.
Selection preview incrementally primes that same closure; releasing a kitchen
releases its scoped references. Existing item IDs, recipes, network protocol
and source catalog remain unchanged. The release root generator follows
literal resource paths, including the lazy FOOD_PATHS registry. Unknown
constructed inventory paths fall back conservatively to the full catalog.

Prior isolated validation: all 44 kitchens opened and displayed required
ingredients with zero cache misses; preview→shift 158/126 ms on levels 1/12.
Startup RSS 136.1→110.9 MB, home startup 1.88→1.52 s (isolated Linux test;
actual device performance unmeasured). Two-player 100 ms RTT/3% loss test
both entered shift and guest completed sashimi, but existing door-sync
assertion was not resolved; not a full network-suite pass.
