extends "res://levels/shared/chapter_deck.gd"
func _tiles()->void:
	var colors:=["c6a58a","ceb299","dcc2a7","c6aa93"]
	for i in tiles.x:
		for j in tiles.y:
			var x:float=(i+.5)*PITCH-extent.x
			var z:float=(j+.5)*PITCH-extent.y
			var hotzone:bool=absf(x)<1.8 and absf(z)<1.2
			var hue:String=("b8937e" if (i+j)%2 else "a8897b") if hotzone else colors[(i*7+j*3)%colors.size()]
			art.box(Vector3(x,-.022,z),Vector3(PITCH-.032,.07,PITCH-.032),hue)
	for side in [-1,1]:
		art.box(Vector3(side*(extent.x-.06),-.03,0),Vector3(.12,.10,extent.y*2),"876f5c")
		art.box(Vector3(0,-.03,side*(extent.y-.06)),Vector3(extent.x*2,.10,.12),"876f5c")
