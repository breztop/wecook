extends "res://kitchen/world/kitchen_station.gd"
## Authoritative-clock visual reveal of a normal existing ingredient stock.
## While overhead it has no targeting or collision; after touching the deck
## this is the exact ordinary crate, with its stable registered station ID.
@export var drop_at := 150.3
@export var drop_seconds := .8
@export var drop_height := 5.8
var landed := false
var home_y:=0.0
var original_layer:=0
var original_mask:=0

func _ready()->void:
	super._ready()
	home_y=position.y
	original_layer=collision_layer
	original_mask=collision_mask
	seek_drop(0.0)

func seek_drop(seconds:float)->bool:
	var was:=landed
	landed=seconds>=drop_at+drop_seconds
	visible=seconds>=drop_at
	var t:=clampf((seconds-drop_at)/drop_seconds,0,1)
	position.y=home_y+drop_height*(1.0-t*t)
	if landed:position.y=home_y
	collision_layer=original_layer if landed else 0
	collision_mask=original_mask if landed else 0
	return landed and not was

func horizontal_offset(from:Vector3)->Vector3:
	return super.horizontal_offset(from) if landed else Vector3(999,0,999)
