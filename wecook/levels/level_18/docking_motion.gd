extends "res://levels/shared/shift_motion.gd"
## Admit a small approaching/detaching docking seam, not the open river.
## A deterministic query; no packet, input, station type or physics rewrite.
const DOCK_GAP := .26
const Drop := preload("res://levels/shared/timed_stock_drop.gd")
var drops:Array[Drop]=[]
var markers:Array[MeshInstance3D]=[]
var drop_art:=Art.new()
@onready var upper:Piece=$Platform0
@onready var ferry:Piece=$Platform1
@onready var lower:Piece=$Platform2

func bind(stations:Dictionary)->void:
	add_child(drop_art)
	for station in stations.values():
		if station is Drop:
			drops.append(station)
			var marker:=drop_art.ring(Vector3(station.position.x,.025,station.position.z),.53,.055,"efb259")
			marker.hide()
			markers.append(marker)
	super.bind(stations)

func support(point:Vector3)->Piece:
	var actual:=super.support(point)
	if actual:return actual
	var bridge:=ferry.area()
	var a:=upper.area()
	var b:=lower.area()
	# A player's full width remains on the shared X corridor; genuine large
	# gaps and the outside perimeter remain unsafe.
	if point.x<maxf(bridge.position.x,a.position.x)+.04 or point.x>minf(bridge.end.x,a.end.x)-.04:return null
	var gap_a:=bridge.position.y-a.end.y
	if gap_a>=-.001 and gap_a<=DOCK_GAP and point.z>=a.end.y-.001 and point.z<=bridge.position.y+.001:
		return upper if point.z-a.end.y<bridge.position.y-point.z else ferry
	var gap_b:=b.position.y-bridge.end.y
	if gap_b>=-.001 and gap_b<=DOCK_GAP and point.z>=bridge.end.y-.001 and point.z<=b.position.y+.001:
		return ferry if point.z-bridge.end.y<b.position.y-point.z else lower
	return null

# On the exact touchdown frame, avoid embedding a chef who stood on the
# marked landing tile. Only authority changes positions; sync uses normal poses.
func clear_landing(stock:Drop)->void:
	if room.flight.replica:return
	for actor in room.actor_ids:
		var cook=room.cooks[actor]
		if stock.horizontal_offset(cook.position).length()>=.34:continue
		for direction in [Vector3.LEFT,Vector3.FORWARD,Vector3.BACK,Vector3.RIGHT]:
			var at:Vector3=stock.position+direction*1.27
			at.y=.025
			if support(at)!=lower or not room.flight._clear(at):continue
			var other=room.cooks.get(3-actor)
			if other and room.co_op and at.distance_to(other.position)<.7:continue
			cook.position=at
			cook.velocity=Vector3.ZERO
			break

func seek(seconds:float)->void:
	super.seek(seconds)
	var age:=seconds-change_at
	# Shake only wooden hull visuals, never the collision, station anchors or
	# the authoritative deck position. Decays within a second of transition.
	var pulse:=maxf(0.0,1.0-absf(age-.35)/.85)
	for deck in [upper,ferry,lower]:
		deck.art.rotation.z=.012*pulse*sin(age*29.0)
		deck.art.position.y=.055*pulse*absf(sin(age*25.0))
	for i in drops.size():
		var stock:=drops[i]
		var landed_now:=stock.seek_drop(seconds)
		markers[i].visible=seconds>=stock.drop_at-1.1 and seconds<stock.drop_at+stock.drop_seconds
		if landed_now:clear_landing(stock)
