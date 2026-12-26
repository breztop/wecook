# Bao shop shared production chain (development)
Append-only 32 Item IDs 253–284, 4 Kind IDs 22–25, 6 unique recipe IDs
(1 << 38…43). Existing meals and old STEAM kept; new BAO_MIX is independent
of the existing dumpling/cake mixer. Proofing takes six seconds automatically,
maturity waits indefinitely. Each slot remains one portion; shared visuals
do not create extra items. BAO_ROLL/FORM require a hold. The host serializes
slot accesses and timers in the same five-field snapshot: item, timer,
working, revision, stack. The game's network handshake is 24, incompatible
with 23; NetLink unchanged.
Shared meshes: original pleated bao and flower roll are each one GLB, the
other food stages and equipment are TSCN compositions. Existing pork, bok
choy, spring onion GLBs are reused; other ingredients stay unchanged.
Rule fixture: 54 checks, 0 failures, both actors serve a completed dish,
early pickup/uncooked hatch rejected; original kitchen rule suite 0 failures.
Formal level maps and two-sided form are later steps; no claim of actual
Android, full snapshot or weak-network verification yet.
