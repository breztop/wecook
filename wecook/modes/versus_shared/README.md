# Kitchen Clash — shared arena

This arena uses one real Kitchen, not a copy of the rival kitchen behind a disabled viewport. The west/east stations are x-mirrored on a continuous 28.32×11.8 m platform. Player number permanently selects the corresponding order ledger, independent of which half they visit.

- Both players receive the same fixed schedule and single-cook score tuning for the selected five-, ten-, or fifteen-minute round; only their own serving hatch accepts their dishes.
- Each kitchen has an obstacle factory. It starts producing at the round start, stocks one crate every 30 seconds after pickup, and never accumulates more than one. Use with empty hands to collect your own crate. A carrier cannot take food, but can place the crate on a valid free floor tile in either kitchen using normal Use. The tile preview and host command share LayoutCore occupancy, real physics/player/parcel validation. A placed crate has solid collision and lasts 30 seconds. Either player can use the common held-work interaction to clear it in three seconds, with progress paused on release or moving away. Factory production is independent of placement and clearing.
- Ordinary rival surfaces are inaccessible; thrown ingredients cannot be deposited outside the owner's kitchen or caught by an opponent.
- The usual host authority validates movement and interactions. Factory charge and obstacle clear progress use existing station-slot timers. Four pooled obstacle stations and two placement proxies have stable IDs. The guest receives shared inventory, both hands, movements, its own order ledger, host score/served fields, and a fixed-size bounded mode extension for carry bits, obstacle tile and lifetime. Mode version 2 replaces switch semantics; protocol 36 stays unchanged.
- Same-device local split-screen uses two cameras in one World3D with one actual Kitchen simulation; it shares existing input, recipe HUD and pause/result panels.
- Online game clients use their own camera. Scene path: `res://modes/versus/levels/shared_arena/kitchen.tscn`. Local: `res://modes/versus/levels/shared_arena/local_match.tscn`.

Regression entry: `godot --headless --path wecook --script tests/shared_duel_flow.gd`. Requires the companion versus duration/HUD update and game mode-selection wiring.
