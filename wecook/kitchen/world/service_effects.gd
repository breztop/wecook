extends MultiMeshInstance3D

# Sample confirmed changes once, never from prediction or movement replay.
signal sound(cue: StringName)

const State := preload("res://kitchen/rules/kitchen_state.gd")
const CAPACITY := 112
const GOLD := Color("#ffbd23")
const MINT := Color("#93ffca")
const WATER := Color("#64daff")
const CLOUD := Color("#ffefd1")
const FIRE := Color("#ff6225")
const SMOKE := Color("#44314e")
static var _mix_ready: Array = State.MIX.values()
static var _cooked_ready: Array = State.COOKED.values()

class Puff:
	var pos: Vector3
	var speed: Vector3
	var tint: Color
	var age := 0.0
	var size: float
	var gravity: float
	var life: float

var particles: Array[Puff] = []
# Reuse expired particles; the live+spare count never exceeds CAPACITY.
var _spare_puffs: Array[Puff] = []
var _previous_items: Dictionary[StringName, int] = {}
var previous := {}
var last_sound := {}
var clock := 0.0
var finished := false
@onready var kitchen := get_parent()


func _ready() -> void:
	var ball := SphereMesh.new()
	ball.radial_segments = 10
	ball.rings = 5
	var paint := StandardMaterial3D.new()
	paint.vertex_color_use_as_albedo = true
	paint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	paint.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	ball.material = paint
	multimesh = MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.use_colors = true
	multimesh.mesh = ball
	multimesh.instance_count = CAPACITY
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	reset()


func reset() -> void:
	_spare_puffs.append_array(particles)
	particles.clear()
	set_process(false)
	multimesh.visible_instance_count = 0
	_previous_items.clear()
	previous.clear()
	last_sound.clear()
	clock = 0
	finished = false


func _process(delta: float) -> void:
	if kitchen.shift_paused:
		return
	for i in range(particles.size() - 1, -1, -1):
		var p := particles[i]
		p.age += delta
		if p.age >= p.life:
			_spare_puffs.append(p)
			particles.remove_at(i)
			continue
		p.speed.y -= p.gravity * delta
		p.pos += p.speed * delta
	multimesh.visible_instance_count = particles.size()
	if particles.is_empty():
		set_process(false)
		return
	for i in particles.size():
		var p := particles[i]
		var t := p.age / p.life
		var size := p.size * (1.0 + t if p.gravity == 0 else 1.0 - t * 0.4)
		var scale3 := Vector3.ONE * size
		if p.tint == GOLD:
			scale3.z *= 0.28
		var basis := Basis(Vector3.UP, p.age * 12).scaled_local(scale3)
		multimesh.set_instance_transform(i, Transform3D(basis, p.pos))
		multimesh.set_instance_color(i, Color(p.tint, 1.0 - t * t))


func _burst(at: Vector3, tint: Color, count: int, size: float, lift: float, gravity := 0.0) -> void:
	for i in mini(count, CAPACITY - particles.size()):
		var p: Puff = Puff.new() if _spare_puffs.is_empty() else _spare_puffs.pop_back()
		p.age = 0.0
		p.pos = at + Vector3(randf_range(-0.15, 0.15), 0, randf_range(-0.13, 0.13))
		p.tint = tint
		p.size = size * randf_range(0.65, 1.2)
		var spread := 0.27 if gravity == 0 else 1.32
		p.speed = Vector3(randf_range(-spread, spread), lift * randf_range(0.7, 1.2), randf_range(-spread, spread))
		p.gravity = gravity
		p.life = 0.64 if gravity == 0 else clampf(2 * lift / gravity, 0.17, 0.8)
		particles.append(p)
	if not particles.is_empty():
		set_process(true)


func _change(key: String, value: int) -> bool:
	var changed: bool = previous.get(key, 0) != value
	previous[key] = value
	return changed


func _play(key: StringName, period := 0.06) -> void:
	if clock >= last_sound.get(key, -1.0):
		sound.emit(key)
		last_sound[key] = clock + period


# Animate the displayed meshes only after the host confirms a plate exchange.
# The item anchors (interaction positions) never move.
func _plate_glide(anchor: Node3D, source: Vector3) -> void:
	var offset := (anchor.global_basis.inverse() * (source - anchor.global_position)).limit_length(.62)
	for child in anchor.get_children():
		if child is not Node3D:
			continue
		var end: Vector3 = child.position
		child.position = end + offset + Vector3.UP * .08
		var tween := child.create_tween()
		tween.tween_property(child, "position", end, .16).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)


func _animate_plate_exchange(actor: int, held: int) -> bool:
	var cook = kitchen.cooks[actor]
	var nearest = null
	var best := 2.25
	for id in kitchen.stations:
		var slot := kitchen.state.slots[id] as State.Slot
		if slot.kind != State.Kind.COUNTER or slot.item != State.Item.PLATE or _previous_items.get(id, State.Item.EMPTY) != held:
			continue
		var station = kitchen.stations[id]
		var distance: float = cook.global_position.distance_to(station.global_position)
		if distance < best:
			best = distance
			nearest = station
	if nearest != null:
		_plate_glide(cook.hand_view, nearest.item_view.global_position)
		_plate_glide(nearest.item_view, cook.hand_view.global_position)
		return true
	return false


func sample() -> void:
	if kitchen.shift_paused or finished:
		return
	var state: State = kitchen.state
	var last_clock := clock
	clock = state.elapsed
	if kitchen.scene_file_path.contains("level_06"):
		if last_clock < 120 and clock >= 120:
			_play(&"dash")
		if last_clock < 130 and clock >= 130:
			_play(&"dock")
	if kitchen.motion:
		if "tracks" in kitchen.motion:
			for track in kitchen.motion.tracks:
				for key in track:
					if _change("belt" + key, state.slots[key].item):
						_play(&"conveyor", 0.45)
		for part in kitchen.motion.pieces:
			if part.travel.is_zero_approx() or part.mode not in [0, 2]:
				continue
			var moving: bool = part.offset(clock).distance_to(part.offset(clock + 0.04)) > 0.001
			if _change("rail" + str(part.name), int(moving)):
				_play(&"conveyor" if moving else &"dock", 0.4)
	var beat := _change("beat", floori(clock * 15))
	for actor in kitchen.actor_ids:
		var cook = kitchen.cooks[actor]
		var at: Vector3 = cook.position + Vector3.UP * 0.09
		if kitchen.motion and not kitchen.motion.portals.is_empty():
			var touching := false
			for gate in kitchen.motion.portals:
				touching = touching or at.distance_to(gate) < 0.2
			if _change("portal%d" % actor, int(touching)) and touching:
				_play(&"portal", 0.3)
		var held := state.held_item(actor)
		var names := [&"dash", &"throw", &"catch", &"pickup", &"laugh", &"fall", &"respawn", &"merge"]
		var special := false
		for i in names.size():
			var index: int = (actor - 1) * names.size() + i
			if _change("event%d" % index, kitchen.cues[index]):
				cook.gesture(names[i])
				if names[i] == &"merge" and previous.get("hand%d" % actor, State.Item.EMPTY) == State.Item.PLATE and _animate_plate_exchange(actor, held):
					cook.reach()
					_play(&"ceramic")
					_burst(at + Vector3.UP * .72, MINT, 5, .043, .72, 6)
				_play(&"splash" if names[i] == &"fall" and kitchen.motion and kitchen.motion.water_gaps else names[i])
				special = true
				if names[i] in [&"fall", &"respawn"]:
					_burst(at, Color("#75dfff") if names[i] == &"fall" else GOLD, 16, 0.11, 2.8, 8)
				if i == 2:
					_burst(at + Vector3.UP * 0.55, MINT, 8, 0.09, 1.5, 7)
		if _change("hand%d" % actor, held) and not special:
			cook.reach()
			_play(&"place" if held == State.Item.EMPTY else &"pickup")
		if _change("impact%d" % actor, cook.impact):
			cook.gesture(&"hit")
			_play(&"hit")
			_burst(at, CLOUD, 7, 0.14, 1.1, 7)
		if beat and cook.dash_left > 0:
			_burst(at - cook.dash_direction * 0.31, CLOUD, 6, 0.18, 0.52)
		elif cook.velocity.length() > 1.4:
			_play(&"step", 0.225)
	for id in kitchen.stations:
		var station = kitchen.stations[id]
		var slot := state.slots[id]
		# Counters still participate in the confirmed plate-glide history, but
		# passive stations have no particles/sounds to sample or transform.
		var changed: bool = _previous_items.get(id, State.Item.EMPTY) != slot.item
		if changed:
			_previous_items[id] = slot.item
		match slot.kind:
			State.Kind.MIXER, State.Kind.OVEN, State.Kind.STEAM, State.Kind.GRIDDLE, State.Kind.SOUP, State.Kind.SEAFOOD_GRILL:
				if changed and (slot.item in _mix_ready or slot.item in _cooked_ready):
					_play(&"ready")
				if changed and slot.item == State.Item.BURNT:
					_play(&"burn")
				if slot.timer > 0 and slot.item != State.Item.BURNT:
					match slot.kind:
						State.Kind.MIXER: _play(&"mixer", 0.44)
						State.Kind.STEAM, State.Kind.SOUP: _play(&"steam", 0.6)
						State.Kind.OVEN: _play(&"oven", 0.8)
						_: _play(&"sizzle", 0.5)
					if beat:
						var at: Vector3 = station.item_view.global_position + Vector3.UP * 0.11
						_burst(at, CLOUD, 1, 0.08, 1.1)
			State.Kind.PREP:
				if beat and slot.working and slot.item in State.CHOPPABLE:
					var at: Vector3 = station.item_view.global_position + Vector3.UP * 0.11
					_burst(at, FIRE if slot.item == State.Item.PEPPER else MINT, 2, 0.059, 1.44, 10)
					_play(&"knife" if floori(clock * 5) % 2 else &"chop", 0.19)
			State.Kind.STOVE,State.Kind.RANGE, State.Kind.PAN, State.Kind.FRYER:
				if slot.item in State.CHOPPED or slot.item in State.BOILING or slot.item in State.FRYING or (slot.item in State.DISHES or slot.item in State.FULL_POTS or slot.item in State.HOT):
					_play(&"boil" if slot.kind == State.Kind.RANGE else &"sizzle", 0.41)
					if beat:
						var at: Vector3 = station.item_view.global_position + Vector3.UP * 0.11
						_burst(at, CLOUD, 2 if (slot.item in State.DISHES or slot.item in State.FULL_POTS or slot.item in State.HOT) else 1, 0.102, 1.05)
						_burst(at + Vector3(0, -0.12, 0.32), FIRE, 2, 0.088, 1.0, 10)
						_burst(at, GOLD, 1, 0.047, 0.79, 8)
					if (slot.item in State.DISHES or slot.item in State.FULL_POTS or slot.item in State.HOT):
						if changed:
							var at: Vector3 = station.item_view.global_position + Vector3.UP * 0.11
							_burst(at, GOLD, 9, 0.09, 2.1, 8)
							_play(&"ready")
						var left := state.heat_time(slot) + state.rules.burn_grace - slot.timer
						if left <= 3:
							_play(&"alarm", maxf(0.18, left * 0.28))
				elif slot.item in State.BURNT:
					if changed:
						_play(&"burn")
					if beat:
						var at: Vector3 = station.item_view.global_position + Vector3.UP * 0.11
						_burst(at, SMOKE, 2, 0.235, 1.31)
			State.Kind.SINK:
				if beat and slot.working and slot.timer > 0:
					var at: Vector3 = station.item_view.global_position + Vector3.UP * 0.11
					_burst(at, WATER, 3, 0.103, 1.92, 8)
					_burst(at, CLOUD, 1, 0.087, 0.82)
					_play(&"wash", 0.34)
				if _change("washed", state.plates_washed):
					var at: Vector3 = station.item_view.global_position + Vector3.UP * 0.11
					_burst(at, MINT, 12, 0.105, 2.4, 9)
					_play(&"clean")
					_play(&"ceramic")
			State.Kind.HATCH:
				if station.pass_section != 2 and _change("served", state.served):
					var at: Vector3 = station.item_view.global_position + Vector3.UP * 0.11
					station.trim.dispatch(state.last_dish)
					if station.pass_style == 0:
						_play(&"service_bell")
					_burst(at, GOLD, 16, 0.155, 3.25, 9)
					_play(&"combo" if state.streak > 1 else &"serve")
					for cook in kitchen.cooks.values():
						if cook.position.distance_to(station.position) < 1.95:
							cook.gesture(&"serve")
	if _change("expired", state.missed):
		_play(&"expired")
	if _change("issued", state.orders.size() + state.served + state.missed) and state.phase == State.Phase.RUNNING:
		_play(&"ticket")
	var left := ceili(state.rules.duration - clock)
	if not state.practice and _change("seconds", left) and left in range(1, 11):
		_play(&"tick")
	if state.phase == State.Phase.FINISHED:
		finished = true
		_play(&"win" if state.practice or state.stars() > 0 else &"expired")
