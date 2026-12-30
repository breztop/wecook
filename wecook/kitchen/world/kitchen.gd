extends Node3D

signal shift_finished

const State := preload("res://kitchen/rules/kitchen_state.gd")
const Controls := preload("res://game/local_input.gd")
const Station := preload("res://kitchen/world/kitchen_station.gd")
const Cook := preload("res://actors/kitchen_player.gd")
const ROAST_RULES := preload("res://levels/shared/roast.tres")
const REACH := 0.84

@export var item_models: Dictionary[State.Item, PackedScene] = {}

@export var level_rules: State.Rules = ROAST_RULES

# Per-actor monotonic counters survive dropped snapshots. Never emit from movement replay.
enum Cue { DASH, THROW, CATCH, PICK, LAUGH, FALL, RESPAWN, MERGE, COUNT }
# Local-only outcome; packet schema and cue indices remain unchanged.
enum UseResult { OUT_OF_RANGE, REJECTED, HOLD, APPLIED, UNCHANGED }
var cues := PackedInt32Array()
var effects := preload("res://kitchen/world/service_effects.gd").new()
var flight := preload("res://kitchen/world/food_flight.gd").new()
var state: State
var controls := Controls.new()
var stations: Dictionary[StringName, Station] = {}
var _sink_pairs: Dictionary[StringName, StringName] = {}
var portion_scenes: Dictionary[int, PackedScene] = {}
var focused: Dictionary[int, StringName] = {}
var _hold_targets: Dictionary[int, StringName] = {}
var _mouse_throw_axis: Dictionary[int, Vector2] = {}
var actor_ids: Array[int] = [1]
var co_op := false
var shift_paused := false
var networked := false
var mouse_aim_enabled := true
var simulation_only := false
var preview_only := false
var follow_actor := 0
var _solo_camera_follow := false
@export var bounds := Vector2(7.2,4.1)
var zoom_index := 1.0
var _manual_overview_zoom := false
const MIN_VIEW_SPAN := 5.95
const FULL_VIEW := 3.0
var workers := 0
const FOLLOW_RATE := 17.0

@onready var cooks: Dictionary[int, Cook] = {1: $World/Cook, 2: $World/Cook2}
@onready var spawns: Dictionary[int, Marker3D] = {1: $World/Spawn, 2: $World/Spawn2}
const Motion := preload("res://kitchen/world/room_motion.gd")
@onready var motion: Motion = get_node_or_null("World/Motion")
@onready var camera: Camera3D = $World/Camera
@onready var _overview := camera.position
@onready var _overview_size := camera.size
@onready var _overview_fov := camera.fov


signal respawned(actor: int)
var recovery := {1: 0.0, 2: 0.0}
var spawn_decks := {}


func fallen(actor: int) -> bool:
	return recovery[actor] > 0


func can_laugh(actor: int) -> bool:
	return actor in actor_ids and not fallen(actor) and not shift_paused and state.phase == State.Phase.RUNNING and state.held_item(actor) == State.Item.EMPTY and cooks[actor].dash_left <= 0 and not (workers & actor)


func laugh(actor: int) -> bool:
	if not can_laugh(actor):
		return false
	mark(actor, Cue.LAUGH)
	return true


func set_recovery(actor: int, left: float) -> void:
	var was := fallen(actor)
	recovery[actor] = left
	var cook := cooks[actor]
	if was != fallen(actor):
		cook.collision_layer = 0 if left > 0 else 2
		cook.collision_mask = 0 if left > 0 else 3
		if left > 0:
			cook.velocity = Vector3.ZERO
			cook.dash_left = 0
			focused[actor] = &""
			flight.aiming[actor] = false
			controls.buffer.clear()
		else:
			cook.reset_to(spawns[actor])
			var deck = spawn_decks.get(actor)
			if deck:
				cook.position += deck.position - deck.home
			respawned.emit(actor)
	cook.show_recovery(left, state.rules.respawn_seconds)


func _food_plan(preview: bool) -> Dictionary:
	var stocks: Array[int] = []
	for child in $World/Stations.get_children():
		if child is Station and child.crate_item != State.Item.EMPTY:
			stocks.append(child.crate_item)
	return Station.ItemView.visual_plan(stocks, level_rules, preview)

func _enter_tree() -> void:
	Station.ItemView.begin_food_scope(get_instance_id(), _food_plan(preview_only))

func _exit_tree() -> void:
	Station.ItemView.end_food_scope(get_instance_id(), preview_only, get_tree())

func prewarm_food_for_match() -> void:
	Station.ItemView.warm_preview(get_instance_id(), _food_plan(false), get_tree())

func _ready() -> void:
	if has_node("World/Lighting"):
		var rig := $World/Lighting
		var env: Environment = $World/Environment.environment.duplicate()
		$World/Environment.environment = env
		preload("res://ui/lighting.gd").apply(env, rig.get_child(0), rig.get_child(1), false, scene_file_path.contains("level_07") or scene_file_path.contains("level_08"))
	get_viewport().size_changed.connect(_fit_view)
	_fit_view()
	add_child(effects)
	add_child(flight)
	if simulation_only:
		set_process(false)
		set_process_unhandled_input(false)
		flight.set_process(false)
	if preview_only:
		for light in $World.find_children("*", "Light3D", true, false):
			light.shadow_enabled = false
	else:
		flight.caught.connect(mark.bind(Cue.CATCH))
		flight.thrown.connect(mark.bind(Cue.THROW))
		flight.picked.connect(mark.bind(Cue.PICK))
		controls.install_actions()
	if level_rules == null:
		push_error("Assign a level resource to the kitchen scene.")
		set_physics_process(false)
		return
	state = State.new(level_rules)
	var config_error := level_rules.validation_error()
	if not config_error.is_empty():
		push_error(config_error)
		set_physics_process(false)
		return
	# Author the wash unit as a single scene. Motion and targeting use
	# station positions in the same coordinate space as every other tile.
	for unit in $World/Stations.get_children():
		if unit is Station and unit.kind == State.Kind.SINK and unit.has_node("Drain"):
			var drain := unit.get_node("Drain") as Station
			_sink_pairs[unit.station_id] = drain.station_id
			drain.reparent($World/Stations)
			# Keep the distinct interaction ID/collider but move the complete
			# wash unit together on any authored moving deck.
			if motion:
				motion.attach_station_pair(unit.station_id,drain.station_id)
	for child in $World/Stations.get_children():
		var station := child as Station
		if station == null:
			continue
		if not state.register_station(station.station_id, station.kind, station.crate_item):
			push_error("Invalid or duplicate station ID: %s" % station.station_id)
			continue
		stations[station.station_id] = station
		station.item_view.models = item_models
	_bind_sink_pairs()
	if motion:
		motion.bind(stations)
	portion_scenes = preload("res://kitchen/world/kitchen_scenery.gd").prepare(self, stations)
	if not portion_scenes.is_empty():
		for station in stations.values():
			station.item_view.portion_scenes = portion_scenes
	for cook in cooks.values():
		cook.hand_view.models = item_models
		cook.hand_view.portion_scenes = portion_scenes
	_reset_cooks()
	refresh_world()


# State replacements by level-local subclasses retain the authored pair.
func _bind_sink_pairs() -> void:
	for sink_id in _sink_pairs:
		if not state.register_sink_pair(sink_id, _sink_pairs[sink_id]):
			push_error("Invalid sink/drain pair: %s" % sink_id)


# Only the map preview calls this on a disabled, isolated kitchen.
func prepare_preview() -> void:
	for actor in actor_ids:
		var cook := cooks[actor]
		if motion:
			var deck := motion.support(cook.position)
			if deck:
				cook.reparent(deck)
		# Animate the idle pose without driving the character or starting a shift.
		cook.process_mode = Node.PROCESS_MODE_ALWAYS
		cook.set_process(true)
	for station in stations.values():
		if station.kind == State.Kind.HATCH:
			station.trim.process_mode = Node.PROCESS_MODE_ALWAYS


# Camera movement is local presentation, independent of network prediction.
# Solo play opts in explicitly; shared local and online camera policy is unchanged.
func set_view(actor: int, solo_follow := false) -> void:
	follow_actor = actor
	_solo_camera_follow = solo_follow and actor == 1 and not co_op and not networked
	_manual_overview_zoom = false
	_fit_view()


func _fit_view() -> void:
	if not is_inside_tree():
		return
	var viewport := get_viewport().get_visible_rect().size
	var extra := maxf(1,16.0*viewport.y/(9.0*maxf(1,viewport.x)))
	var close := not preview_only and zoom_index < FULL_VIEW and (follow_actor != 0 or _manual_overview_zoom)
	# Camera3D.size is ignored in perspective mode. Interpolate visible
	# height on the kitchen plane, with the actual overview at 100%.
	var perspective := camera.projection == Camera3D.PROJECTION_PERSPECTIVE
	var diameter := 2.0 * _overview.length()
	var full_span := diameter * tan(deg_to_rad(_overview_fov) * 0.5) if perspective else _overview_size
	full_span *= extra
	var span := lerpf(minf(MIN_VIEW_SPAN, full_span), full_span, zoom_index / FULL_VIEW) if close else full_span
	if perspective:
		camera.fov = rad_to_deg(2.0 * atan(span / diameter))
	else:
		camera.size = span
	var tracking := (close and follow_actor != 0) or (not preview_only and not simulation_only and _solo_camera_follow)
	camera.position = _camera_target() if tracking else _overview
	set_process(tracking)


func set_zoom(value: float) -> void:
	zoom_index = clampf(value, 0.0, FULL_VIEW)
	_manual_overview_zoom = true
	_fit_view()


func change_zoom(step: float) -> void:
	set_zoom(fposmod(zoom_index + step, FULL_VIEW + 1.0))


func _unhandled_input(event: InputEvent) -> void:
	if shift_paused or not follow_actor or not event is InputEventMouseButton or not event.pressed:
		return
	if event.button_index in [MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN]:
		var step := 1 if event.button_index == MOUSE_BUTTON_WHEEL_DOWN else -1
		change_zoom(clampf(zoom_index + step * 0.2, 0.0, FULL_VIEW) - zoom_index)


func _camera_target() -> Vector3:
	if _solo_camera_follow:
		return _solo_camera_target()
	var cook := cooks[follow_actor]
	var at := cook.position + cook.velocity.slide(Vector3.UP).limit_length(5.2)*0.04
	var limit := (bounds - Vector2(2.18,1.34)).max(Vector2.ZERO)
	# The authored overview may already be offset (e.g. the two phases
	# of level 28). Pan from its floor intersection, not world origin.
	var look := -camera.basis.z
	var center := _overview
	if absf(look.y) > .001:
		center += look * (-_overview.y / look.y)
	var target := Vector3(clampf(at.x,-limit.x,limit.x),0,clampf(at.z,-limit.y,limit.y))
	return _overview + (target-center).slide(Vector3.UP) * clampf(FULL_VIEW - zoom_index, 0.0, 1.0)


# Calculate the framing against the authored overview, not the previous frame.
# This prevents drift and works for both perspective and orthographic kitchens.
# At 100% keep the full-map composition unless the chef approaches its edge.
# Closer views follow the chef toward centre, preserving the authored camera tilt.
func _solo_camera_target() -> Vector3:
	var cook := cooks[1]
	var focus := cook.global_position + Vector3.UP * 0.45
	focus += cook.velocity.slide(Vector3.UP).limit_length(5.2) * 0.04
	var viewport := get_viewport().get_visible_rect()
	if viewport.size.x < 1.0 or viewport.size.y < 1.0:
		return _overview
	var parent := camera.get_parent_node_3d()
	var offset := parent.global_basis * (camera.position - _overview)
	var at_overview := camera.unproject_position(focus + offset)
	var center_weight := clampf(FULL_VIEW - zoom_index, 0.0, 1.0)
	var desired := at_overview.lerp(viewport.get_center(), center_weight)
	# Keep some space around the chef even when the authored overview is too
	# narrow. Limit the pan to what framing requires instead of chasing input.
	var margin := viewport.size * Vector2(0.09, 0.12)
	var safe := Rect2(viewport.position + margin, viewport.size - margin * 2.0)
	desired = desired.clamp(safe.position, safe.end)
	var ray_origin := camera.project_ray_origin(desired)
	var ray := camera.project_ray_normal(desired)
	if absf(ray.y) < 0.001:
		return _overview
	var hit := ray_origin + ray * ((focus.y - ray_origin.y) / ray.y)
	var shift := parent.global_basis.inverse() * (focus - hit).slide(Vector3.UP)
	return camera.position + shift


func _process(delta: float) -> void:
	if not shift_paused and state.phase == State.Phase.RUNNING:
		var target := _camera_target()
		camera.position = target + ((camera.position-target)*exp(-FOLLOW_RATE*delta)).limit_length(0.55)


func _physics_process(delta: float) -> void:
	if motion and flight.replica and state.phase == State.Phase.RUNNING and not shift_paused:
		motion.advance(flight.food, minf(motion.clock+delta,state.elapsed+0.15), flight._clear, true)
		flight.render()
	if not networked and state.phase == State.Phase.RUNNING and not shift_paused:
		_step(delta)
		refresh_world()


func start_shift(local_co_op: bool = false, practice_mode: bool = false) -> void:
	co_op = local_co_op
	actor_ids.assign([1, 2] if co_op else [1])
	state.rules = level_rules.resolved(actor_ids.size())
	state.start(actor_ids, practice_mode)
	if motion:
		motion.reset(co_op)
	_reset_cooks()
	set_shift_paused(false)


func set_shift_paused(paused: bool) -> void:
	shift_paused = paused
	_mouse_throw_axis.clear()
	workers = 0
	controls.buffer.clear()
	_hold_targets.clear()
	refresh_world()


func mark(actor: int, cue: Cue) -> void:
	cues[(actor - 1) * Cue.COUNT + cue] += 1


func set_spawn_order(swapped: bool) -> void:
	spawns[1] = $World/Spawn2 if swapped else $World/Spawn
	spawns[2] = $World/Spawn if swapped else $World/Spawn2
	_reset_cooks()


func _reset_cooks() -> void:
	_mouse_throw_axis.clear()
	effects.reset()
	cues.resize(2 * Cue.COUNT)
	cues.fill(0)
	flight.reset()
	focused.clear()
	_hold_targets.clear()
	for actor_id in cooks:
		recovery[actor_id] = 0.0
		cooks[actor_id].show_recovery(0, 1)
		if motion:
			spawn_decks[actor_id] = motion.support(spawns[actor_id].position)
		var active := actor_id in actor_ids
		var cook := cooks[actor_id]
		cook.visible = active
		cook.collision_layer = 2 if active else 0
		cook.collision_mask = 3 if active else 0
		cook.reset_to(spawns[actor_id])
		cook.hand_view.show_item(State.Item.EMPTY)


# Shared local/online aim path. Mouse is optional; the normal stick/keyboard
# keeps its old directional throw. Hold right mouse during Q to refine aim,
# retain that directional and distance adjustment until the throw releases.
func throw_axis(actor: int, movement: Vector2, input_actor: int) -> Vector2:
	var held := controls.throwing(input_actor)
	var was_aiming: bool = flight.aiming[actor]
	var cook := cooks[actor]
	if mouse_aim_enabled and input_actor == 1 and (held or was_aiming) and Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT):
		var cursor := get_viewport().get_mouse_position()
		var origin := camera.project_ray_origin(cursor)
		var ray := camera.project_ray_normal(cursor)
		if absf(ray.y) > .0001:
			var plane := origin + ray * ((cook.global_position.y - origin.y) / ray.y)
			var delta := (plane - cook.global_position).slide(Vector3.UP)
			if delta.length() > .20:
				_mouse_throw_axis[actor] = flight.encode_fine_axis(actor, Vector2(delta.x, delta.z), delta.length())
	var aiming_now := held or was_aiming
	if not aiming_now:
		_mouse_throw_axis.erase(actor)
	if aiming_now and _mouse_throw_axis.has(actor):
		return _mouse_throw_axis[actor]
	var right := camera.global_basis.x.slide(Vector3.UP).normalized()
	var back := camera.global_basis.z.slide(Vector3.UP).normalized()
	var heading := cook.facing if movement.is_zero_approx() else (right * movement.x + back * movement.y).normalized()
	return Vector2(heading.x, heading.z)


func _step(delta: float) -> void:
	for actor_id in actor_ids:
		var direction := controls.movement(actor_id, co_op)
		if controls.dash_pressed(actor_id) and try_dash(actor_id, direction):
			_hold_targets.erase(actor_id)
		drive_actor(actor_id, direction, delta)
		var axis := throw_axis(actor_id, direction, actor_id)
		flight.aim_axes[actor_id] = axis
		flight.aiming[actor_id] = controls.throwing(actor_id)
		if controls.released_throw(actor_id):
			if flight.launch(actor_id, axis):
				_hold_targets.erase(actor_id)
			_mouse_throw_axis.erase(actor_id)
	# Execute the selected press exactly once before advancing moving platforms.
	# Never use the re-focused target calculated by the following simulation tick.
	for actor_id in actor_ids:
		var cook := cooks[actor_id]
		var ground := flight.nearby(actor_id)
		var target := target_for(cook)
		if controls.consume_use(actor_id, ground != 0 or target != &"", delta, cook.dash_left):
			_hold_targets.erase(actor_id)
			if ground:
				flight.pick(actor_id, ground)
			elif target:
				var result := try_interact_result(actor_id, target)
				if result in [UseResult.HOLD, UseResult.APPLIED]:
					_hold_targets[actor_id] = target
		if not controls.use_held(actor_id):
			_hold_targets.erase(actor_id)
	advance_work(delta, _hold_targets)


func try_dash(actor: int, direction: Vector2) -> bool:
	if actor not in actor_ids or fallen(actor) or shift_paused or state.phase != State.Phase.RUNNING:
		return false
	var cook := cooks[actor]
	if cook.cooldown > 0.0001:
		return false
	mark(actor, Cue.DASH)
	cook.dash(Vector3(direction.x, 0, direction.y))
	return true


func drive_actor(actor_id: int, axis: Vector2, delta: float) -> void:
	if fallen(actor_id):
		return
	var right := camera.global_basis.x.slide(Vector3.UP).normalized()
	var back := camera.global_basis.z.slide(Vector3.UP).normalized()
	var cook := cooks[actor_id]
	var before := cook.position
	cook.drive(right * axis.x + back * axis.y, delta, motion != null)
	if motion:
		var drift := motion.flow(before)
		if not drift.is_zero_approx():
			cook.move_and_collide(drift*delta)
		var walked_to := cook.position
		var lost := motion.carry(cook, before, delta, state.rules.allow_falls and not flight.replica)
		cook.compensate_platform(cook.position - walked_to)
		if lost:
			state.lose_food(actor_id)
			set_recovery(actor_id, state.rules.respawn_seconds)
			mark(actor_id, Cue.FALL)


# Network presses are resolved once by the host. Held work still uses the same
# range and station checks as keyboard input.
func advance_work(delta: float, holds: Dictionary[int, StringName]) -> void:
	for actor_id in actor_ids:
		var cook := cooks[actor_id]
		var locked: StringName = holds.get(actor_id, &"")
		if fallen(actor_id):
			holds.erase(actor_id)
			set_recovery(actor_id, 0.0 if recovery[actor_id] <= delta + 0.000001 else recovery[actor_id] - delta)
			if not fallen(actor_id):
				mark(actor_id, Cue.RESPAWN)
		elif _can_reach(cook, locked):
			focused[actor_id] = locked
		else:
			holds.erase(actor_id)
	flight.advance(delta, holds)
	state.advance(delta, holds)
	if motion:
		motion.advance(flight.food,state.elapsed,flight._clear)
	workers = 0
	for id in holds:
		if state.held_item(id) == State.Item.EMPTY:
			workers |= id
	for actor_id in actor_ids:
		if not holds.has(actor_id):
			focused[actor_id] = target_for(cooks[actor_id])
	if state.phase == State.Phase.FINISHED:
		_on_shift_finished()


# Legacy callers still receive a bool; the host uses the explicit outcome.
func try_interact(actor_id: int, station_id: StringName) -> bool:
	return try_interact_result(actor_id, station_id) in [UseResult.HOLD, UseResult.APPLIED, UseResult.UNCHANGED]


func try_interact_result(actor_id: int, station_id: StringName) -> UseResult:
	if state.phase != State.Phase.RUNNING or shift_paused or actor_id not in actor_ids:
		return UseResult.OUT_OF_RANGE
	if fallen(actor_id) or not _can_reach(cooks[actor_id], station_id):
		return UseResult.OUT_OF_RANGE
	var cook := cooks[actor_id]
	if cook.dash_left > 0:
		return UseResult.OUT_OF_RANGE
	var decision := state.resolve_hand_plan(actor_id, station_id)
	var action := decision.x as State.HandAction
	if action == State.HandAction.REJECT:
		state._announce(actor_id, state.action_hint(actor_id, station_id, action))
		return UseResult.REJECTED
	if action == State.HandAction.CRIMP:
		var offset := stations[station_id].to_local(cook.global_position)
		if absf(offset.z) < absf(offset.x):
			state._announce(actor_id, tr("Press north or south side"))
			return UseResult.REJECTED
		var before := state.slots[station_id].timer
		if not state.bao_crimp_press(actor_id, station_id, 1 if offset.z < 0 else 2):
			return UseResult.REJECTED
		if state.slots[station_id].timer == before:
			return UseResult.UNCHANGED
	else:
		action = state.apply_hand(actor_id, station_id, action, Vector2i(decision.y, decision.z))
		if action == State.HandAction.REJECT:
			state._announce(actor_id, state.action_hint(actor_id, station_id, action))
			return UseResult.REJECTED
	# Only confirmed actions or legal hold starts animate and change focus.
	cook.face(stations[station_id].horizontal_offset(cook.global_position))
	cook.reach()
	if action in [State.HandAction.PLATE_SWAP, State.HandAction.MERGE_PLATES]:
		mark(actor_id, Cue.MERGE)
	if not networked and state.phase == State.Phase.FINISHED:
		_on_shift_finished()
	return UseResult.HOLD if action == State.HandAction.HOLD else UseResult.APPLIED


func _can_reach(cook: Cook, station_id: StringName) -> bool:
	var station: Station = stations.get(station_id)
	return station != null and station.horizontal_offset(cook.global_position).length() <= REACH


# The guest moves ahead of the last host snapshot. Preview the station the
# next press will actually target, keeping active work locked to the host.
func preview_guest_target() -> void:
	var actor := 2 if co_op else 1
	if flight.replica and not shift_paused and state.phase == State.Phase.RUNNING and not (workers & actor):
		focused[actor] = target_for(cooks[actor])


# Seams are valid interaction areas. Rank actual tabletop edges, aim direction
# and distance; a small usability bonus breaks close ties without stealing focus.
func target_for(cook: Cook) -> StringName:
	if fallen(cook.cook_number) or cook.dash_left > 0 or flight.nearby(cook.cook_number):
		return &""
	var best_rank := INF
	var best: StringName = &""
	for id in stations:
		var station := stations[id]
		if station.kind == State.Kind.CATCH and not station.focus_available(state):
			continue
		var offset := station.horizontal_offset(cook.global_position)
		var distance := offset.length()
		if distance > REACH:
			continue
		var center := (station.global_position - cook.global_position).slide(Vector3.UP)
		var towards := center.normalized() if not center.is_zero_approx() else offset.normalized()
		var rank := distance + .055 * center.length() - towards.dot(cook.facing) * .32
		if state.can_use(cook.cook_number, id):
			rank -= .12
		if focused.get(cook.cook_number, &"") == id:
			rank -= .035
		if rank < best_rank or (is_equal_approx(rank, best_rank) and String(id) < String(best)):
			best = id
			best_rank = rank
	return best


func _on_shift_finished() -> void:
	flight.reset()
	focused.clear()
	_hold_targets.clear()
	shift_finished.emit()


func refresh_world() -> void:
	if simulation_only:
		return
	flight.render()
	for id in stations:
		var focus_mask := 0
		if not shift_paused and state.phase == State.Phase.RUNNING:
			for actor_id in actor_ids:
				if focused.get(actor_id, &"") == id:
					focus_mask |= actor_id
		stations[id].render_slot(state, focus_mask, flight.replica and not shift_paused)
	for actor_id in actor_ids:
		var cook := cooks[actor_id]
		if motion and not fallen(actor_id):
			# Keep network movement planar. Apply the same height profile to
			# the visible chef and held items on the host and the replica.
			cook.set_elevation(motion.height(cook.position))
		cook.celebrating = state.phase == State.Phase.FINISHED and (state.practice or state.stars() > 0)
		cook.aiming = flight.aiming[actor_id] and (state.held_item(actor_id) in State.RAW or state.held_item(actor_id) in State.CHOPPED)
		cook.set_process(not shift_paused and (state.phase == State.Phase.RUNNING or cook.celebrating))
		var slot: State.Slot = state.slots.get(focused.get(actor_id, &""))
		cook.work_time = -1.0
		if workers & actor_id and slot != null and slot.working and state.held_item(actor_id) == State.Item.EMPTY:
			if (slot.kind == State.Kind.PREP and slot.item in State.CHOPPABLE) or (slot.kind == State.Kind.SINK and slot.stack > 0) or (slot.kind == State.Kind.RINSE and State.RINSE_MAP.has(slot.item)):
				cook.washing = slot.kind in [State.Kind.SINK,State.Kind.RINSE]
				cook.work_time = slot.timer
		cook.hand_view.show_item(state.held_item(actor_id), state.dirty_hands.get(actor_id, 1))
	if not preview_only:
		effects.sample()
