extends "res://levels/shared/flagstone_deck.gd"

## Canyon work zones retain distinct color palettes.
func _tiles() -> void:
	var shades := SANDSTONE
	match paving:
		"prep_clay":shades=["c18d70","d0a482","bf946e","d5a780","cba17a"]
		"oven_stone":shades=["ad957b","bbab95","c6b69d","b69f8b","bca58f"]
		"service_cream":shades=["e0cbb2","d7bfa0","ead5bb","dbc4a8","cdb99f"]
	_flagstone_tiles(15621, shades)
