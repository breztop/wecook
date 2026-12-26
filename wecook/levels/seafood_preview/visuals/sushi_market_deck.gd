extends "res://levels/shared/chapter_deck.gd"
# A paved fish-market forecourt: sea-glass ceramic bands distinguish prep from service.
func _tiles()->void:
	var colors:=["c2c8b6","b8c4b6","cad0bf","d0d6c3"]
	for i in tiles.x:
		for j in tiles.y:
			var x:float=(i+.5)*PITCH-extent.x
			var z:float=(j+.5)*PITCH-extent.y
			var edge:bool=i==0 or i==tiles.x-1 or j==0 or j==tiles.y-1
			var color:String=("8bb5aa" if (i+j)%2==0 else "9cc2b5") if edge else colors[(i*7+j*3)%colors.size()]
			art.box(Vector3(x,-.023,z),Vector3(PITCH-.035,.063,PITCH-.035),color)
			if edge:
				art.box(Vector3(x,.011,z),Vector3(PITCH-.09,.011,.045),"d8ded0")
	for sx in [-1,1]:
		art.box(Vector3(sx*(extent.x-.06),-.025,0),Vector3(.12,.10,extent.y*2),"567e75")
		art.box(Vector3(0,-.025,sx*(extent.y-.06)),Vector3(extent.x*2,.10,.12),"567e75")
