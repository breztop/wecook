extends SceneTree

const Kitchen := preload("res://kitchen/world/kitchen.gd")
const Catalog := preload("res://levels/catalog.gd")
const Sync := preload("res://network/kitchen_sync.gd")
const Pass := preload("res://kitchen/rules/food_pass.gd")
const Item := Kitchen.State.Item

var failures := 0
var room: Kitchen


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	for i in range(3,10):
		room = load(Catalog.folder(i) + "kitchen.tscn").instantiate()
		root.add_child(room)
		room.start_shift(true)
		await _frames(4)
		var cook := room.cooks[1]
		var before := cook.position
		var decks := room.motion.decks
		var station := room.stations[&"prep"]
		var start := station.position
		_check(room.motion.support(before)!=null,"supported spawn")
		match i+1:
			4:
				cook.position = Vector3(-1,0,-2.36)
				var food := _loose(Vector3(1,0,2.36))
				await _frames(40)
				_check(cook.position.x > -0.1 and food.target.x < 0.1, "opposing belts carry body and food")
			5,7:
				var food := _loose(before+Vector3.RIGHT*0.85)
				var at := food.target
				var worst := 0.0
				for frame in 340:
					await physics_frame
					var relative := station.position - start
					worst = maxf(worst, (food.target - at - relative).length())
					worst = maxf(worst, (cook.position - before - relative).slide(Vector3.UP).length())
				_check(worst < 0.01, "frame-by-frame relative stability")
				var shift := station.position-start
				_check(shift.z>0.5,"moving prep table")
				_check(absf(cook.position.z-before.z-shift.z)<0.05,"chef stays on raft")
				_check((food.target-at).is_equal_approx(shift) or (food.target-at-shift).length()<0.01,"floor stock follows raft")
				if i==6:
					_check(not decks.back().visible,"no shortcut in duo")
					cook.position = Vector3(-1.6,0,0)
					room.state.hands[1] = Item.CUT_POTATO
					room.cooks[2].position = Vector3(2.0,0,0)
					_check(room.flight.launch(1,Vector2.RIGHT),"throw across river")
					await _frames(34)
					_check(room.state.held_item(2)==Item.CUT_POTATO,"catch across river")
			6:
				var supply := room.stations[&"lettuce"]
				var from := supply.position
				await _frames(110)
				cook.position = room.motion.get_node("Spark0").position + Vector3.RIGHT*0.15
				await _frames(16)
				_check(cook.position.x > -3.0,"fire pushes out of danger")
				await _frames(163)
				_check(supply.position.x > from.x+1.0,"moving supply")
			8:
				var ferry = decks[1]
				cook.position = Vector3(-4.7,0,0)
				Input.action_press("move_right")
				await _frames(39)
				Input.action_release("move_right")
				await _frames(4)
				_check(room.motion.support(cook.position)==ferry,"walk onto central platform")
				await _frames(235)
				_check(room.motion.support(cook.position)==ferry and cook.position.x > -0.1,"ride to opposite side")
				Input.action_press("move_right")
				await _frames(65)
				Input.action_release("move_right")
				_check(room.motion.support(cook.position)==decks[2],"walk off at right dock")
			9,10:
				var tray := room.stations[&"shuttle"]
				var parcel := Item.BEEF_PASTA_DISH if i==8 else Item.BEEF_WRAP_DISH
				cook.position = Vector3(-1.68,0,tray.position.z)
				room.cooks[2].position = Vector3(1.68,0,tray.position.z)
				room.state.hands[2] = parcel
				_check(room.try_interact(2,&"shuttle"),"load dinner at right dock")
				_check(not room.try_interact(1,&"shuttle"),"out of reach across gap")
				await _frames(218)
				_check(room.try_interact(1,&"shuttle") and room.state.held_item(1)==parcel,"collect at left dock")
				_check(room.state.held_item(2)==Item.EMPTY and room.state.slots[&"shuttle"].item==Item.EMPTY,"unique transfer")
				Input.action_press("move_right")
				await _frames(35)
				Input.action_release("move_right")
				_check(cook.position.x < -1.15,"cannot walk over void")
		if i in [4, 6]:
			var loose := _loose(station.position + Vector3.RIGHT * 1.18)
			var origin := loose.target - station.position
			var drift := 0.0
			for tick in 1600:
				await physics_frame
				drift = maxf(drift, (loose.target - station.position - origin).length())
			_check(drift < 0.01, "food drift over multiple reversals")
		var now := room.motion.clock
		var frozen := station.position
		room.set_shift_paused(true)
		await _frames(12)
		_check(room.motion.clock==now and station.position==frozen,"pause freezes mechanisms")
		var sync := Sync.new(room)
		var packet := sync.snapshot(1,1)
		room.start_shift(true)
		_check(station.position.is_equal_approx(start) and room.motion.clock==0,"reset deck and stations")
		_check(packet.size()<=1200 and sync.apply(packet,1,0)==1,"motion snapshot round trip")
		_check(absf(room.motion.clock-now)<0.002 and station.position.distance_to(frozen)<0.01,"client restored phase")
		room.start_shift(false,true)
		if i in [6,8,9]:
			_check(room.motion.support(Vector3.ZERO)==decks.back(),"solo bridge enabled")
			cook.position=Vector3(-1.75,0,0)
			Input.action_press("move_right")
			await _frames(50)
			Input.action_release("move_right")
			_check(cook.position.x>1.3,"solo crosses the gap")
		room.free()
	print("motion checks: %d failures"%failures)
	quit(int(failures!=0))


func _loose(at:Vector3) -> Pass.Parcel:
	var parcel := Pass.Parcel.new()
	parcel.target=at
	parcel.item=Item.BEEF
	parcel.owner=1
	parcel.age=Pass.TIME
	room.flight.food.parcels[1]=parcel
	return parcel


func _frames(count:int) -> void:
	for frame in count:
		await physics_frame


func _check(ok:bool,message:String) -> void:
	if not ok:
		failures+=1
		push_error(room.name+" "+message+" "+str(room.cooks[1].position))
