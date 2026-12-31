extends "res://tests/world42_green_lan.gd"
## Same real two-ingredient recipe and finite automatic plate flow; this
## larger stock-room map needs its own stable ID and safe search rectangle.
func green_level_id()->int:return 41
func green_bounds()->Rect2i:return Rect2i(-16, -12, 33, 22)
