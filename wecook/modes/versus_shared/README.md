# Kitchen Clash — shared arena

This arena uses one real Kitchen, not a copy of the rival kitchen behind a disabled viewport. The west/east stations are x-mirrored on a continuous 28.32×11.8 m platform. Player number permanently selects the corresponding order ledger, independent of which half they visit.

- Both players receive the same fixed schedule and single-cook score tuning for the selected five-, ten-, or fifteen-minute round; only their own serving hatch accepts their dishes.
- A rival may press the red switch with empty hands. The adjacent crate occupies one aisle for four seconds (15-second recharge). This does not close the alternate route. Host rejects the activation if the area contains a chef or a loose parcel. Defender can clear the crate immediately without resetting recharge.
- Ordinary rival surfaces are inaccessible; thrown ingredients cannot be deposited outside the owner's kitchen or caught by an opponent.
- The usual host authority validates movement and interactions. Existing station-slot timers carry obstruction/cooldown state; the guest's replica receives the same shared inventory, both hands and movements, and its own order ledger. Shared mode appends two int32 fields (host score and served count), scoped by the new mode identity/version.
- Same-device local split-screen uses two cameras in one World3D with one actual Kitchen simulation; it shares existing input, recipe HUD and pause/result panels.
- Online game clients use their own camera. Scene path: `res://modes/versus/levels/shared_arena/kitchen.tscn`. Local: `res://modes/versus/levels/shared_arena/local_match.tscn`.

Regression entry: `godot --headless --path wecook --script tests/shared_duel_flow.gd`. Requires the companion versus duration/HUD update and game mode-selection wiring.
