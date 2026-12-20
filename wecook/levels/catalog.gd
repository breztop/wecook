extends RefCounted

const NAMES := [
	"Orbital Pier",
	"Blossom Market",
	"Crystal Cove",
	"Tea Garden",
	"Twin Beacons",
	"Lantern Alley",
	"Polar Relay",
	"Jade Harbor",
	"Meteor Run",
	"Festival Finale",
]


static func folder(index: int) -> String:
	return "res://levels/level_%02d/" % (index + 1)


static func rules(index: int) -> Resource:
	return load(folder(index) + "level_%02d.tres" % (index + 1))
