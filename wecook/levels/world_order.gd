extends RefCounted
## The world map displays positions in this sequence. Entries are stable,
## zero-based recipe/scene IDs from Catalog (level_01 = 0). Never renumber
## a scene or save slot when moving its map position. New levels get new IDs.
## To add a stop, extend the authored map layout and region boundaries too.
const IDS := [
	0, 1, 44, 2, 3, 45, 4, 46, 6, 7, 8, 5, 9,
	10, 11, 12, 13, 14, 15, 16, 17, 19, 18,
	20, 21, 22, 23, 24, 25, 26, 27, 28, 29,
	30, 31, 32, 33, 34, 35, 36, 37, 38, 39,
	40, 41, 42, 43, 47,
]
# Negative slots denote the centre of a starter island, already served by
# the original roads. Ordinary slots retain their physical road topology.
const PHYSICAL := [
	0, 1, -1, 2, 3, -2, 4, -3, 5, 6, 7, 8, 9,
	10, 11, 12, 13, 14, 15, 16, 17, 18, 19,
	20, 21, 22, 23, 24, 25, 26, 27, 28, 29,
	30, 31, 32, 33, 34, 35, 36, 37, 38, 39,
	40, 41, 42, 43, 44,
]
const TUTORIAL_IDS := [44,45,46]
const DISPLAY_GROUPS := [13,17,23,29,35,41,48]

static func tutorial(id: int) -> bool:
	return id in TUTORIAL_IDS


static func physical_stop(stop: int) -> int:
	return PHYSICAL[stop]


static func stop_from_physical(physical: int) -> int:
	return PHYSICAL.find(physical)


static func region_of(stop: int) -> int:
	var physical := physical_stop(stop)
	return -physical-1 if physical < 0 else physical/2


static func level_id(stop: int) -> int:
	return IDS[stop] if stop in range(IDS.size()) else -1


static func stop_for_id(id: int) -> int:
	return IDS.find(id)


static func display_number(id: int) -> int:
	return stop_for_id(id) + 1
