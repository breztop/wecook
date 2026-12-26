extends RefCounted

const NAMES := [
	"Sashimi Street",
	"Canal Sushi",
	"Tea House",
	"Lantern Express",
	"Twin Balloons",
	"Storm Chasers",
	"River Fry",
	"Cloud Crossing",
	"Sky Relay",
	"Ember Mine",
	"Ore Express",
	"Wheelhouse",
	"Sunset Pizzeria",
	"Step Right Up",
	"Red Rock Pizzeria",
	"Oasis Market",
	"Fry Parade",
	"High Water",
	"Crossing Lights",
	"Driftwood",
	"Morning Harbor",
	"Harbor Sushi Market",
	"Harbor Hot Kitchen",
	"The Rolling Pit",
	"Three Carriers",
	"High Altitude Grill",
	"The Cargo Lift",
	"Portal Pancakes",
	"Four Corners",
	"Warp Kitchen",
	"Cloud Bakery",
	"Island Hoppers",
	"Cocoa Express",
	"Firelight Feast",
	"Serpent Run",
	"Seven Courses",
	"Morning Bun Shop",
	"Fresh Pork Bun Shop",
	"Green Market Lane",
	"City Gate Breakfast",
	"Lantern Roll Street",
	"Pass the Basket",
	"Red Wall Kitchen",
	"The Last Conveyor",
]


static func folder(index: int) -> String:
	return "res://levels/level_%02d/" % (index + 1)


static func rules(index: int) -> Resource:
	return load(folder(index) + "level_%02d.tres" % (index + 1))
