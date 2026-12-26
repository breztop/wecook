extends "res://kitchen/world/campaign_deck.gd"

## Level 13's original 1.92-second travelling legs are unchanged; the
## docking windows each gain 1.2s (2.08 -> 3.28), independently of frame rate.
const DOCK_SECONDS := 3.28
const LEG_SECONDS := 1.92
const CYCLE_SECONDS := 2.0 * (DOCK_SECONDS + LEG_SECONDS)

func offset(seconds: float) -> Vector3:
	var phase := fposmod(seconds + delay + DOCK_SECONDS*.5, CYCLE_SECONDS)
	if phase < DOCK_SECONDS:
		return Vector3.ZERO
	phase -= DOCK_SECONDS
	if phase < LEG_SECONDS:
		return travel * smoothstep(0.0,1.0,phase/LEG_SECONDS)
	phase -= LEG_SECONDS
	if phase < DOCK_SECONDS:
		return travel
	phase -= DOCK_SECONDS
	return travel * (1.0-smoothstep(0.0,1.0,phase/LEG_SECONDS))
