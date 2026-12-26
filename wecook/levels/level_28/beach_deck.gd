extends "res://levels/shared/chapter_deck.gd"
## A single sandy surface instead of a kitchen tile pattern.
func _tiles() -> void:
	art.box(Vector3(0,-.015,0),Vector3(extent.x*2,.052,extent.y*2),"d7ba87")
	for side in [-1,1]:
		for i in range(tiles.x):
			var x: float = -extent.x+(i+.5)*PITCH
			art.box(Vector3(x,.014,side*(extent.y-.15)),Vector3(.78,.035,.20),"c5a876")
