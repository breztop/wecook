extends Node3D
const Target := preload("res://kitchen/world/interaction_target.gd")
const Map = preload("res://modes/restaurant/levels/corner.gd")
const Menu = preload("res://modes/restaurant/data/menu.gd")
const Cooking = preload("res://modes/restaurant/rules/cooking.gd")
const View = preload("res://kitchen/world/kitchen_item_view.gd")
const Ticket = preload("ticket.gd")
const Guest = preload("res://assets/restaurant/guests/guest.tscn")
const Cook = preload("res://actors/cook.tscn")
const Shadow = preload("res://kitchen/world/contact_shadow.gd")
const Stage = preload("res://assets/restaurant/stage/restaurant_stage.tscn")
const ViewCamera = preload("res://modes/restaurant/world/dining_camera.gd")
const StationArt = preload("res://modes/restaurant/world/station_art.gd")
const PizzaOven = preload("res://kitchen/world/pizza_oven.gd")
const Day = preload("res://modes/restaurant/rules/day.gd")
const Logistics = preload("res://modes/restaurant/automation/automation_system.gd")
const Tutorial := preload("res://modes/restaurant/data/tutorial_course.gd")
var food_plan_key: Array = []
var station_art := StationArt.new()
var station_effects := preload("res://kitchen/world/service_effects.gd").new()
var _effects_round := -1
var view_camera := ViewCamera.new()
var camera = Camera3D.new()
var chefs = []
var marks = []
var stations = []
var customers = []
# QA/performance monitor: number of station presentations actually refreshed.
var last_station_updates := 0
var revision = -1
var _aim_cache := {}
var work_focus := {}
enum Placement { BLOCKED, SERVICE_BLOCKED, READY }
const PLACEMENT_COLORS := [Color("ff604ca0"),Color("ffc867b5"),Color("58ecac99")]
var _placement_cache := {}
var _service_route_cache := {}
var _split_cache := {}
var splitter_plan_evaluations:=0
var _split_layout_key:Array=[]
var _split_at:Dictionary={}
var placement_evaluations := 0
var _flow_before: Array = []
var _flow_clock := -1.0
var _flow_round := -1
var _has_automation := false
var font = SystemFont.new()
const Layout = preload("res://modes/restaurant/building/layout.gd")
var home = true
var spills = Node3D.new()
var spill_nodes := {}
const SpillArt = preload("res://assets/restaurant/stage/spill.gdshader")
var spill_mesh := PlaneMesh.new()
var spill_material := ShaderMaterial.new()
var stage: Node3D
var stage_key := Vector2i(-1, -1)
var previews = []
var opening_decor_guide: Node3D
var opening_destination_guide: Node3D
var opening_service_guide: Node3D
var _opening_destination_cache := {}
var zone = Node3D.new()


func box(
	parent: Node3D, pos: Vector3, size: Vector3, tint: String, texture: Texture2D = null
) -> MeshInstance3D:
	var mesh = BoxMesh.new()
	mesh.size = size
	var node = MeshInstance3D.new()
	node.mesh = mesh
	node.position = pos
	var mat = StandardMaterial3D.new()
	mat.albedo_color = Color(tint)
	mat.roughness = .83
	if texture:
		mat.albedo_texture = texture
		mat.uv1_scale = Vector3(size.x / 3.6, size.z / 3.6, 1)
	node.material_override = mat
	parent.add_child(node)
	return node


func barrier(parent: Node3D, pos: Vector3, size: Vector3):
	var body = StaticBody3D.new()
	var hit = CollisionShape3D.new()
	hit.shape = BoxShape3D.new()
	hit.shape.size = size
	body.position = pos
	body.add_child(hit)
	parent.add_child(body)


func caption(parent: Node3D, y: float, tint: Color = Color.WHITE) -> Label3D:
	var label = Label3D.new()
	label.font = font
	label.position.y = y
	label.font_size = 44
	label.pixel_size = .0068
	label.outline_size = 9
	label.outline_modulate = Color("213237")
	label.modulate = tint
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.no_depth_test = true
	label.render_priority = 5
	parent.add_child(label)
	return label



# Guest badges are bounded by the actual seating pitch, so three adjacent
# tables remain readable in both overview and personal view. Long dish names
# are presented in the target hint; the real dish model stays on the ticket.
static func guest_badge(g: Dictionary, english: bool, queue_leader: bool) -> String:
	var seconds := "%ds" % maxi(0, ceili(g.left))
	match g.state:
		"order":
			var pickup: bool = g.get("pickup",-1) >= 0
			return ("Pickup" if pickup else "Order") + "\n" + seconds if english else ("外带" if pickup else "点餐") + "\n" + seconds
		"wait":
			return seconds
		"queue":
			if queue_leader: return ("×%d · " % g.size if g.size > 1 else "") + seconds
		"ready":
			return "OK" if english else "已上菜"
	return ""

static func badge_width(label: Label3D, value: String) -> float:
	var width := 1.0
	for line in value.split("\n"):
		width = maxf(width, label.font.get_string_size(line,HORIZONTAL_ALIGNMENT_LEFT,-1,label.font_size).x + 2*label.outline_size)
	return width

func _guest_badge(label: Label3D, value: String) -> void:
	if label.text == value: return
	label.text = value
	label.outline_size = 6
	label.pixel_size = minf(.009, .94 / badge_width(label,value))

func _ready():
	font.font_names = ["Noto Sans CJK SC", "Microsoft YaHei", "PingFang SC"]
	font.font_weight = 800
	station_effects.external_sampling = true
	add_child(station_effects)
	add_child(camera)
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.current = true
	camera.rotation_degrees.x = -55
	var env = Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("536365")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("e4edff")
	env.ambient_light_energy = .27
	camera.environment = env
	var sun = DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-55, -34, 0)
	sun.light_color = Color("fff0de")
	sun.light_energy = .60
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 38
	add_child(sun)
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	sun.shadow_opacity = .80
	sun.shadow_blur = 1.4
	sun.shadow_normal_bias = .55
	sun.shadow_bias = .065
	var fill := DirectionalLight3D.new()
	fill.rotation_degrees = Vector3(-43, 135, 0)
	fill.light_color = Color("c2deff")
	fill.light_energy = .08
	add_child(fill)
	stage = Stage.instantiate()
	add_child(stage)
	# Keep all existing furniture/chef/guest bounds and collisions unchanged.
	for side in [-1, 1]:
		barrier(self, Vector3(side * 8.04, 1, 0), Vector3(.48, 3, 12))
		barrier(self, Vector3(0, 1, side * 5.64), Vector3(16, 3, .48))
	barrier(self, Vector3(0, -.2, 0), Vector3(16, .4, 11))
	add_child(zone)
	add_child(spills)
	spill_mesh.size = Vector2(.98,.90)
	spill_material.shader = SpillArt
	for i in 4:
		var chef = Cook.instantiate()
		chef.cook_number = i + 1
		add_child(chef)
		chefs.append(chef)
		var mark = Node3D.new()
		add_child(mark)
		marks.append(mark)
		var preview = Node3D.new()
		add_child(preview)
		previews.append(preview)
		for offset in [Vector3.ZERO, Vector3.BACK * Map.PITCH]:
			var tile = box(preview, offset, Vector3(1.12, .036, 1.12), "59eab7")
			tile.material_override.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			tile.material_override.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		for signum in [-1, 1]:
			var color = ["ffe176", "7cceff", "ff91cb", "92ffae"][i]
			box(mark, Vector3(.57 * signum, .04, 0), Vector3(.072, .08, 1.17), color)
			box(mark, Vector3(0, .04, .57 * signum), Vector3(1.17, .08, .072), color)


func reset(s: Dictionary, preview: bool):
	station_effects.reset()
	_effects_round = -1
	home = preview
	view_camera.snap = true
	revision = -1
	for i in 4:
		var actor = chefs[i]
		_set_chef_present(actor, (i < s.players and i not in s.offline) or (home and i < 2))
		actor.position = Vector3(-2 + i * 4, 0, 1) if home else Map.world(Layout.SPAWNS[i])
		actor.face(Vector3.BACK if home else Vector3.FORWARD)
		actor.cooldown = 0.0
		actor.dash_left = 0.0
		actor.velocity = Vector3.ZERO
		actor.celebrating = false
		actor.work_time = -1
		actor.hand_view.show_item(Menu.I.EMPTY)
		marks[i].hide()
	clear_guests()
	rebuild(s)
	draw(s, 0.0)


func clear_guests():
	for c in customers:
		_retire_guest(c)
	customers.clear()


# An order's stable array index remains available to network snapshots, but
# departed guests do not retain an invisible character, ticket, or label.
func _retire_guest(c: Dictionary) -> void:
	if is_instance_valid(c.get("body")):
		remove_child(c.body)
		c.body.queue_free()
	c.body = null
	c.label = null
	c.ticket = null
	c.dish = ""


func _guest_view(index: int, g: Dictionary) -> Dictionary:
	while customers.size() <= index:
		customers.append({"body":null,"label":null,"ticket":null,"dish":""})
	var c: Dictionary = customers[index]
	if g.state == "done":
		if is_instance_valid(c.body):_retire_guest(c)
		return c
	if not is_instance_valid(c.body):
		var body := Guest.instantiate()
		add_child(body)
		body.setup(index)
		body.position = guest_world(g.pos)
		c.body = body
		c.label = caption(body,2.0)
	return c


# Keep unchanged visual stations across purchases and layout revisions.
# Signature covers every field read by the constructor; gameplay still owns
# each station dictionary and its order.
func _visual_key(m: Dictionary, theme_index: int, family: int) -> Array:
	return [m.kind, m.cell, m.rot, m.level, m.get("detached", false), theme_index if m.kind in ["chair", "table"] else -1, family == 3 if m.kind == "oven" else false]


# Use the campaign's scoped cache for exactly the current cuisine and
# installed sources; never keep food from every visited restaurant loaded.
# A furniture revision without a changed food plan does not reload food.
func _scope_food(s: Dictionary) -> void:
	var stocks: Array[int] = []
	for m in s.stations:
		if m.kind in Menu.sources:
			var id := Menu.item_id(m.kind)
			if not stocks.has(id): stocks.append(id)
	stocks.sort()
	var dishes := Day.menu(s)
	var key := [home,s.family,stocks,dishes]
	if key == food_plan_key: return
	food_plan_key = key
	var rules := Menu.State.Rules.new()
	for recipe in Menu.rules(s.family).recipes:
		var dish_id = Menu.State.PLATE_MASK.find_key(recipe.components)
		if dish_id != null and Menu.key(dish_id) in dishes:
			rules.recipes.append(recipe)
	View.begin_food_scope(get_instance_id(),View.visual_plan(stocks,rules,home))


func _exit_tree() -> void:
	View.end_food_scope(get_instance_id(),false,get_tree())


func rebuild(s: Dictionary):
	_aim_cache.clear()
	_placement_cache.clear()
	_opening_destination_cache.clear()
	_service_route_cache.clear()
	_split_cache.clear()
	_split_layout_key.clear()
	_split_at.clear()
	_flow_before.clear()
	_flow_clock = -1.0
	_flow_round = -1
	_has_automation = s.stations.any(func(m):return m.kind in Menu.Book.AUTO)
	_scope_food(s)
	var previous := {}
	for visual in stations:
		previous[visual.visual_key] = visual
	var next := []
	for m in s.stations:
		var key := _visual_key(m, s.theme, s.family)
		if previous.has(key):
			next.append(previous[key])
			previous.erase(key)
		else:
			next.append(_build_station(m, s, key))
	for visual in previous.values():
		zone.remove_child(visual.root)
		visual.root.queue_free()
	stations = next
	revision = s.revision


func _build_station(m: Dictionary, s: Dictionary, key: Array) -> Dictionary:
	var root = Node3D.new()
	zone.add_child(root)
	root.position = Map.world(m.cell)
	var kind = m.kind
	var height = .71
	var id = Menu.MACHINES[kind][1]
	if m.level > 1:
		id += "_MK" + str(m.level)
	var center = Vector3.ZERO
	var item_anchor := Vector3.INF
	var pizza_oven: Node3D
	if kind in ["pass","sink"]:
		var offset = Map.world(Map.blocks(m)[1] - m.cell)
		barrier(root, offset + Vector3.UP * .56, Vector3(1.09, 1.12, 1.09))
		if kind == "pass": center = offset * .5
	if kind == "table":
		height = station_art.dining_table(root, s.theme, m.rot * PI/2.0)
		if not m.get("detached", false):
			var seat = Map.world(Map.chair(m) - m.cell)
			station_art.dining_chair(root, seat, m.rot * PI/2.0, s.theme)
			barrier(root, seat + Vector3.UP * .52, Vector3(.95, 1, .95))
	elif kind == "chair":
		height = station_art.dining_chair(root, Vector3.ZERO, PI + m.rot * PI/2.0, s.theme)
	elif kind in ["wall", "window", "door"]:
		height = station_art.partition(root, kind, m.rot)
	else:
		var pizza: bool = kind == "oven" and s.family == 3
		var shared := "counter" if pizza else StationArt.shared_kind(kind, id)
		if not shared.is_empty():
			var anchor := station_art.mount(root, shared, m.rot * PI/2.0)
			if anchor != Vector3.INF:
				item_anchor = anchor
				height = anchor.y
				if pizza:
					# Same hearth, chimney, fire and indicator as the campaign.
					pizza_oven = PizzaOven.new()
					root.add_child(pizza_oven)
					pizza_oven.rotation.y = m.rot*PI/2.0
					item_anchor = Vector3(0,1.01,.355).rotated(Vector3.UP,pizza_oven.rotation.y)
					height = item_anchor.y
				if kind == "pass":
					var second := Node3D.new()
					root.add_child(second)
					second.position = center * 2
					station_art.mount(second, shared, m.rot * PI/2.0)
					var trim := StationArt.Trim.new()
					root.add_child(trim)
					trim.rotation.y = m.rot * PI/2.0
					trim.service_counter(0, 1)
			else:
				shared = ""
		if shared.is_empty():
			height = station_art.appliance(root, kind, id, m.rot * PI/2.0)
	root.add_child(Shadow.new(1.65, 1.65, 4))
	barrier(root, Vector3.UP * .56, Vector3(1.09, 1.12, 1.09))
	var item = View.new()
	root.add_child(item)
	item.position = center + (Vector3.UP*height if item_anchor == Vector3.INF else item_anchor)
	# Existing grabber mesh has a lower claw, not a serving surface on
	# its top; position the item near the actual output arm.
	if kind == "grab":
		item.position = Vector3(0,.90 if m.level==1 else .94,.30).rotated(Vector3.UP,m.rot*PI/2.0)
	var ports: Array[MeshInstance3D] = []
	if kind in Menu.Book.AUTO:
		ports = station_art.automation_ports(root,Logistics.outputs(m),item.position.y)
		if kind=="split":
			# Keep both arrowheads visible beside a carried plate, rather
			# than hiding the preference under the actual food mesh.
			for port in ports:
				var direction:=port.basis.z
				port.position=direction*.50+Vector3.UP*(item.position.y+.14)
	item.oven = is_instance_valid(pizza_oven)
	var base_anchor: Vector3 = item.position
	# Only floor steam/grill have the original mechanism-specific emitter.
	# All ordinary cooking particles now come from shared service_effects.
	var steam := StationArt.FloorStation.mount_process_fx(root,Cooking.kind_of(kind),item.position) if kind in ["steam","seafood_grill"] else null
	var rinse = root.find_child("RinseAppliance",true,false) if kind == "rinse" else null
	var knife = root.find_child("K_CUTTING_BOARD_knife",true,false) if kind == "board" else null
	var stream = root.find_child("WaterStream",true,false) if kind == "sink" else null
	if stream: stream.hide()
	if id == "CRATE":
		station_art.stock(root, item, kind, m.rot * PI/2.0)
	var meter := MeshInstance3D.new()
	StationArt.Trim.configure_meter(meter, Vector3(0, height + .42, .01))
	meter.material_override.albedo_color = Color("#8ef1d8")
	meter.hide()
	root.add_child(meter)
	return {"root":root, "item":item, "anchor":base_anchor, "ports":ports, "pizza_oven":pizza_oven, "steam":steam, "rinse":rinse, "knife":knife, "stream":stream, "last_time":0.0, "last_item":"", "work_age":INF, "meter":meter, "cleaner_lamp":root.find_child("CleaningActive",true,false) if kind=="cleaner" else null, "hint":"", "visual_key":key,
		"draw_key":[], "slot":null, "catch":Cooking.kind_of(kind) == Menu.K.CATCH,
		"garnish":root.get_node_or_null("CoopVisual/CoopTrim")}


# Hidden/unused seats must not reserve physical space or retain held visuals.
func _set_chef_present(actor, present: bool) -> void:
	if actor.visible != present:
		actor.visible = present
	var layer := 2 if present else 0
	if actor.collision_layer != layer:
		actor.collision_layer = layer
	if not present:
		actor.velocity = Vector3.ZERO
		actor.dash_left = 0.0
		actor.washing = false
		actor.work_time = -1
		actor.hand_view.show_item(Menu.I.EMPTY)


func player_cells(s: Dictionary) -> Array:
	var cells = []
	for i in s.players:
		if i not in s.get("offline", []):
			cells.append(Map.grid(chefs[i].position))
	return cells


# Include cells touched by a capsule at grid boundaries for both purchases and placement.
func occupied_by_chefs(s: Dictionary) -> Array:
	var cells = player_cells(s)
	for i in s.players:
		if i in s.get("offline", []):
			continue
		for offset in [Vector3.RIGHT, Vector3.LEFT, Vector3.BACK, Vector3.FORWARD]:
			cells.append(Map.grid(chefs[i].position + offset * .28))
	return cells

# The current layout uses the same cached flood-fill for tutorial and
# status feedback. Chef cell changes (not sub-cell movement) invalidate it.
func service_route_clear(s:Dictionary) -> bool:
	var players:=player_cells(s)
	var key:Array=[s.round,s.revision,players]
	if _service_route_cache.get("key",[])==key:return _service_route_cache["clear"]
	var clear:=Map.accessible(s.stations,players)
	_service_route_cache={"key":key,"clear":clear}
	return clear

# A legal prep placement can still block a service route. Distinguish
# that temporary state from a physically illegal placement, using the
# SAME route check that advance() performs. Cache by cell/layout, not frame.
func placement_state(p:int,s:Dictionary,cell:Vector2i) -> int:
	var held:int=s.moving[p]
	if held<0 or held>=s.stations.size():return Placement.BLOCKED
	var proposal:Dictionary=Map.proposal(s.stations[held],cell,false)
	var occupied:=occupied_by_chefs(s)
	var players:=player_cells(s)
	var key: Array=[s.round,s.revision,held,cell,proposal.rot,occupied,players]
	var cached:Dictionary=_placement_cache.get(p,{})
	if cached.get("key",[])==key:return cached.status
	placement_evaluations+=1
	var plan := Map.edit_plan(s.stations,held,-1,cell,false,occupied)
	var status := Map.Core.preview_plan(s.stations,plan,func(proposed):return Map.accessible(proposed,players))
	_placement_cache[p]={"key":key,"status":status}
	return status

# Only the focused splitters need a read-only plan in the HUD. Reuse
# the occupancy for this layout; evaluate only when local inputs change.
func split_feedback(id:int,s:Dictionary) -> String:
	var layout_key:Array=[s.round,s.revision]
	if _split_layout_key!=layout_key:
		_split_layout_key=layout_key
		_split_at=Map.occupied(s.stations)
		_split_cache.clear()
	var m:Dictionary=s.stations[id]
	var key:Array=[s.family,s.mode,s.stock,s.bin,m.duplicate()]
	for direction in Logistics.outputs(m):
		var next:int=_split_at.get(m.cell+direction,-1)
		key.append(s.stations[next].duplicate() if next>=0 else null)
	var cached:Dictionary=_split_cache.get(id,{})
	if cached.get("key",[])==key:return cached.status
	splitter_plan_evaluations+=1
	var status:=Logistics.splitter_feedback(s,id,_split_at)
	_split_cache[id]={"key":key,"status":status}
	return status

# Both local selection and authoritative validation use this same footprint.
# For dual-cell counters and sinks, approach either side of the real model.
static func _target_diff(pos: Vector3, machine: Dictionary) -> Vector3:
	var center := Map.world(machine.cell)
	if machine.kind in ["pass","sink"]:
		return Target.closest_center(pos,center,Map.world(Map.blocks(machine)[1]))
	return Target.planar(center-pos)


# Client explicitly supplies the highlighted id. The host does not need its
# current best-ranked neighbour to be identical after network/prediction drift.
# It still validates distance and facing against its authoritative position.
func can_reach(p: int, id: int, s: Dictionary) -> bool:
	if id < 0 or id >= s.stations.size() or p < 0 or p >= s.players: return false
	var chef=chefs[p]
	var diff:=_target_diff(chef.position,s.stations[id])
	return Target.reachable(diff,Target.DINING_AUTH_REACH,chef.facing,Target.DINING_AUTH_DOT,false)


# Movement, highlighting and the HUD frequently query the same pose.
# Station placement has a monotonic layout revision; a rebuild clears all
# cached queries. Keep the returned value independent of caller overrides.
func aim(p: int, s: Dictionary) -> Dictionary:
	var chef = chefs[p]
	var moving: int = s.moving[p] if p < s.players else -1
	if revision < 0 or revision != s.get("revision",-1):
		return _scan_aim(p,s)
	var cached: Dictionary = _aim_cache.get(p,{})
	if not cached.is_empty() and cached.pos == chef.position and cached.dir == chef.facing and cached.moving == moving and cached.active == (p < s.players):
		return cached.result.duplicate()
	var result := _scan_aim(p,s)
	_aim_cache[p] = {"pos":chef.position,"dir":chef.facing,"moving":moving,"active":p < s.players,"result":result}
	return result.duplicate()


# Display uses the actual locked work target; a fresh press still calls aim.
func display_aim(p: int, s: Dictionary) -> Dictionary:
	var target: Variant = work_focus.get(p)
	if target is int and target >= 0 and target < s.stations.size():
		return {"id":target,"cell":s.stations[target].cell}
	return aim(p,s)


func _scan_aim(p: int, s: Dictionary) -> Dictionary:
	var chef = chefs[p]
	var dir = chef.facing
	var cell = Map.grid(chef.position + dir * 1.08)
	var best = -1
	var score = INF
	for i in s.stations.size():
		var diff := _target_diff(chef.position,s.stations[i])
		var rank := Target.dining_rank(diff,dir)
		if rank < score:
			score = rank
			best = i
	if best >= 0 and p < s.players and s.moving[p] < 0:
		cell = s.stations[best].cell
	return {"id": best, "cell": cell}

# Match the guest's visible shoes to the cutaway floor, front steps and sidewalk.
static func guest_world(pos: Vector2) -> Vector3:
	var world := Map.world(pos)
	if world.z >= 7.7: world.y = -.373
	elif world.z >= 6.65: world.y = -.11
	return world


# Both peers see the same authoritative item and cooldown state. Skip
# missing/coalesced snapshots or unconfirmed handovers rather than predict.
func _flow_arrivals(s: Dictionary) -> Dictionary:
	var arrivals := {}
	if not _has_automation or home or s.phase != "open" or s.paused:
		_flow_before.clear()
		_flow_clock = -1.0
		return arrivals
	var elapsed: float = s.elapsed
	if _flow_round == s.round and _flow_clock >= 0.0 and elapsed > _flow_clock and elapsed-_flow_clock <= .32:
		arrivals = Logistics.confirmed_visual_transfers(s,_flow_before)
	_flow_before = Logistics.visual_sample(s)
	_flow_clock = elapsed
	_flow_round = s.round
	return arrivals


# First lesson guidance follows the actual movable flower, never the
# fixed seed cell. The normal placement preview and optional safe destination
# are both visual-only; they never restrict the choice of a legal cell.
func _draw_opening_guide(s: Dictionary) -> void:
	var shown: bool = not home and s.mode == "quick" and s.chapter == 1 and s.day == 1 and s.phase == "prep" and not s.get("tutorial_placed",false)
	var decor := -1
	var held := -1
	if shown:
		for id in s.moving:
			if id >= 0 and s.stations[id].kind == "decor":
				held = id
				break
	_draw_opening_destination(s,held)
	if shown:
		for i in s.stations.size():
			if s.stations[i].kind == "decor" and not s.moving.has(i):
				decor = i
				break
	shown = shown and decor >= 0
	if not shown:
		if is_instance_valid(opening_decor_guide): opening_decor_guide.hide()
		return
	if not is_instance_valid(opening_decor_guide):
		opening_decor_guide = Node3D.new()
		opening_decor_guide.name = "OpeningDecorGuide"
		add_child(opening_decor_guide)
		# Same four-edge interaction vocabulary already used by the chef
		# focus, but gold, non-interactive, and only for the active lesson.
		for edge in [-1,1]:
			for spec in [[Vector3(.57*edge,.025,0),Vector3(.07,.05,1.18)],
				[Vector3(0,.025,.57*edge),Vector3(1.18,.05,.07)]]:
				var strip:=box(opening_decor_guide,spec[0],spec[1],"#ffd36b")
				strip.material_override.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
				strip.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var text := caption(opening_decor_guide,1.16,Color("#ffdf8d"))
		text.name = "GuideLabel"
		text.font_size = 42
		text.pixel_size = .009
		text.outline_size = 8
	var label: Label3D = opening_decor_guide.get_node("GuideLabel")
	var title := "Decor" if TranslationServer.get_locale().begins_with("en") else "花艺"
	if label.text != title: label.text = title
	opening_decor_guide.position = Map.world(s.stations[decor].cell)
	opening_decor_guide.show()


# Prefer a nearby side-wall location. Re-evaluate only when the layout or
# relevant chef occupancy changes; never displace a chef or obstruct service.
func _opening_destination(s:Dictionary,held:int) -> Variant:
	var original:Vector2i=s.stations[held].cell
	var occupied:=occupied_by_chefs(s)
	var players:=player_cells(s)
	var key:Array=[s.round,s.revision,held,original,s.stations[held].rot,occupied,players]
	if _opening_destination_cache.get("key",[])==key:return _opening_destination_cache.get("cell")
	var chosen:Variant=null
	var candidate:Dictionary=s.stations[held].duplicate()
	for cell in [original+Vector2i.UP,original+Vector2i.DOWN,original+Vector2i.LEFT,original+Vector2i.RIGHT]:
		candidate.cell=cell
		if not Map.fits(s.stations,candidate,held) or occupied.has(cell):continue
		var staged:Array=s.stations.duplicate()
		staged[held]=candidate
		if Map.accessible(staged,players):
			chosen=cell
			break
	_opening_destination_cache={"key":key,"cell":chosen}
	return chosen


func _draw_opening_destination(s:Dictionary,held:int) -> void:
	var cell:Variant=_opening_destination(s,held) if held>=0 else null
	if cell==null:
		if is_instance_valid(opening_destination_guide):opening_destination_guide.hide()
		return
	if not is_instance_valid(opening_destination_guide):
		opening_destination_guide=Node3D.new()
		opening_destination_guide.name="OpeningDestinationGuide"
		add_child(opening_destination_guide)
		# Four dotted corners make the suggested tile distinct from the solid
		# red/amber/green placement preview, including for color-blind players.
		for x in [-1,1]:
			for z in [-1,1]:
				for spec in [[Vector3(x*.37,.03,z*.52),Vector3(.35,.04,.06)],
					[Vector3(x*.52,.03,z*.37),Vector3(.06,.04,.35)]]:
					var strip:=box(opening_destination_guide,spec[0],spec[1],"#76e4dc")
					strip.material_override.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
					strip.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var text:=caption(opening_destination_guide,.75,Color("#bffaf1"))
		text.name="GuideLabel"
		text.font_size=40
		text.pixel_size=.008
		text.outline_size=8
	var label:Label3D=opening_destination_guide.get_node("GuideLabel")
	var title:=tr("Suggested spot")
	if label.text!=title:label.text=title
	opening_destination_guide.position=Map.world(cell)
	opening_destination_guide.show()


# One reused visual marker for the actionable lesson decision. The second
# lesson only shows recipe/order ambiguity rather than every basic step.
# Existing normal focus/placement previews remain unchanged. Floor corners
# intentionally stay outside the furniture footprint; no gameplay collision.
func _draw_opening_service(s:Dictionary)->void:
	var plan:Dictionary={} if home else Tutorial.service_step(s)
	var target:int=plan.get("target",-1)
	if target<0 or target>=s.stations.size():
		if is_instance_valid(opening_service_guide):opening_service_guide.hide()
		return
	if not is_instance_valid(opening_service_guide):
		opening_service_guide=Node3D.new()
		opening_service_guide.name="OpeningServiceGuide"
		add_child(opening_service_guide)
		var material:=StandardMaterial3D.new()
		material.albedo_color=Color("#ffd36b")
		material.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
		var mesh:=BoxMesh.new()
		mesh.size=Vector3(.30,.045,.065)
		mesh.material=material
		# Four corner pairs in a single draw submission.
		var batch:=MultiMesh.new()
		batch.transform_format=MultiMesh.TRANSFORM_3D
		batch.mesh=mesh
		batch.instance_count=8
		var id:=0
		for x in [-1,1]:
			for z in [-1,1]:
				batch.set_instance_transform(id,Transform3D(Basis.IDENTITY,Vector3(x*.49,.045,z*.65)));id+=1
				batch.set_instance_transform(id,Transform3D(Basis(Vector3.UP,PI/2),Vector3(x*.65,.045,z*.49)));id+=1
		var display:=MultiMeshInstance3D.new()
		display.multimesh=batch
		display.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		opening_service_guide.add_child(display)
		var pointer:=MeshInstance3D.new()
		var arrow:=CylinderMesh.new()
		arrow.top_radius=.13;arrow.bottom_radius=0.0;arrow.height=.22
		arrow.radial_segments=8;arrow.rings=1
		arrow.material=material
		pointer.mesh=arrow
		pointer.position=Vector3(0,1.31,.51)
		pointer.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		opening_service_guide.add_child(pointer)
	var cells:=Map.blocks(s.stations[target])
	var center:Vector2=Vector2(cells[0])
	if cells.size()>1:center=(center+Vector2(cells[1]))*.5
	opening_service_guide.position=Map.world(center)
	# The floor guide can span a two-tile sink without moving its pointer
	# outside the real station footprint.
	var display:MultiMeshInstance3D=opening_service_guide.get_child(0)
	var material:StandardMaterial3D=display.multimesh.mesh.material
	var tint:=Color("#ff786a") if plan.get("urgent",false) else Color("#ffd36b")
	if material.albedo_color!=tint:material.albedo_color=tint
	display.scale=Vector3(2,1,1) if cells.size()>1 and cells[0].x!=cells[1].x else (Vector3(1,1,2) if cells.size()>1 else Vector3.ONE)
	opening_service_guide.show()


func draw(s: Dictionary, dt: float):
	_draw_opening_guide(s)
	_draw_opening_service(s)
	var queue_count: int = s.get("total",0)
	if not home and s.phase == "prep":
		queue_count = Day.count(s)
	view_camera.frame(camera, get_viewport().get_visible_rect().size, chefs, home, dt, queue_count, s.mode=="quick")
	var next_stage := Vector2i(s.layout, s.theme)
	if stage_key != next_stage:
		stage_key = next_stage
		stage.configure(s.layout, s.theme)
	# Preserve the other decals when one tile is cleaned. One mesh and
	# material serve all spills; no collision or texture assets.
	for cell in spill_nodes.keys():
		if not s.spills.has(cell):
			spill_nodes[cell].queue_free()
			spill_nodes.erase(cell)
	for cell in s.spills:
		if not spill_nodes.has(cell):
			var puddle := MeshInstance3D.new()
			puddle.mesh = spill_mesh
			puddle.material_override = spill_material
			puddle.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			puddle.position = Map.world(cell) + Vector3.UP * .018
			puddle.rotation.y = float(posmod(cell.x*17+cell.y*29,8))*PI/4.0
			spills.add_child(puddle)
			spill_nodes[cell] = puddle
	if revision != s.revision:
		rebuild(s)
	var arrivals := _flow_arrivals(s)
	var focused_split:Dictionary={}
	for i in 4:
		var actor = chefs[i]
		if i >= s.players or i in s.offline:
			marks[i].hide()
			previews[i].hide()
			_set_chef_present(actor, home and i < 2)
			continue
		_set_chef_present(actor, true)
		actor.hand_view.show_item(Menu.item_id(s.hands[i]),clampi(s.hand_units[i],1,6) if s.hands[i]=="dirty" else 1)
		actor.celebrating = s.phase == "won"
		var target = display_aim(i, s)
		if target.id>=0 and s.stations[target.id].kind=="split":focused_split[target.id]=true
		marks[i].visible = not home and i < s.players and (target.id >= 0 or s.moving[i] >= 0)
		marks[i].position = Map.world(target.cell)
		var preview = previews[i]
		preview.visible = i < s.players and s.moving[i] >= 0
		if preview.visible:
			var proposal = s.stations[s.moving[i]].duplicate()
			proposal.cell = target.cell
			preview.position = Map.world(target.cell) + Vector3.UP * .09
			preview.rotation_degrees.y = 90 * proposal.rot
			preview.get_child(1).visible = Map.blocks(proposal).size() == 2
			if proposal.kind in ["pass","sink"]:
				preview.rotation_degrees.y += 90
			var tint:Color=PLACEMENT_COLORS[placement_state(i,s,target.cell)]
			for tile in preview.get_children():
				if tile.material_override.albedo_color!=tint:
					tile.material_override.albedo_color=tint
	if _effects_round != s.round:
		station_effects.reset()
		_effects_round = s.round
	var effect_active: bool = not home and not s.paused and s.phase == "open"
	var effect_beat: bool = station_effects.begin_external(s.elapsed, not effect_active)
	last_station_updates = 0
	var locale := TranslationServer.get_locale()
	for i in stations.size():
		var v = stations[i]
		var m = s.stations[i]
		if m.kind=="split":
			var preferred:Vector2i=Logistics.outputs(m)[0]
			for port in v.ports:
				var port_dir:=Vector2i(roundi(port.basis.z.x),roundi(port.basis.z.z))
				port.visible=not home and (s.phase=="prep" or (s.phase=="open" and focused_split.has(i)))
				var material=station_art._port_material if port_dir==preferred else station_art._port_alternate_material
				if port.material_override!=material:port.material_override=material
		# Quiescent furniture and empty workstations keep the last presentation.
		# Work hysteresis, timers, moving previews, guest countdowns, catch
		# animation, active ovens and fire still refresh on every visual tick.
		# No gameplay state is cached or modified, including on replica peers.
		var moving: int = s.moving.find(i)
		var burning: bool = m.get("fire",false)
		var live: bool = v.work_age < .20 or burning or v.has("flame") or v.catch or m.kind in ["rinse","table"] or m.get("pickup",false)
		if is_instance_valid(v.pizza_oven) and m.item not in ["",Menu.key(Menu.I.TRAY_0)]:live = true
		var key: Array = [s.round,s.family,s.phase,s.paused,home,locale,m.item,m.units,m.time,moving,burning,
			s.stock if m.kind == "rack" else 0,s.bin if m.kind == "trash" else 0,m.get("filter","") if m.kind == "grab" else "",s.spills.size() if m.kind=="cleaner" else 0]
		# Sample actual work progression independently of cached visual geometry.
		var previous_time: float = v.last_time
		var previous_item: String = v.last_item
		var previous_units: int = v.get("last_units",m.units)
		v.last_units = m.units
		if m.time > previous_time or (m.item != previous_item and m.time > 0):
			v.work_age = 0.0
		else:
			v.work_age += dt
		v.last_time = m.time
		v.last_item = m.item
		if key!=v.draw_key and Cooking.kind_of(m.kind)>=0:v.slot=Cooking.slot_for(s,m)
		var slot:Menu.State.Slot = v.slot
		var knife_rotation := 0.0
		if slot!=null:
			slot.working = effect_active and v.work_age < .20 and Cooking.work(s,m)
			if is_instance_valid(v.knife):knife_rotation = station_effects.knife_angle(slot)
			if effect_active and moving < 0:
				var washed: bool = m.kind == "sink" and previous_time > 0.0 and m.units < previous_units
				var rules = Menu.rules(s.family)
				var heat_limit: float = Menu.State.FoodRules.heat_time(slot,rules) + rules.burn_grace
				station_effects.sample_station(StringName(str(i)),slot,v.item.global_position,heat_limit,effect_beat,washed)
		if effect_active and burning:
			station_effects._play(&"alarm",.30)
		elif effect_active and m.kind in Menu.Book.AUTO and m.item != "":
			station_effects._play(&"conveyor",.45)
		if not live and key == v.draw_key:
			continue
		v.draw_key = key
		last_station_updates += 1
		var item = m.item
		var title = ""
		if m.kind in Menu.sources and Menu.MACHINES[m.kind][1] == "CRATE":
			item = m.kind
			title = Menu.ITEMS[item][0]
		elif v.catch:
			title = Menu.ITEMS[m.kind][0] if item != "" else tr("等待补充")
		elif m.kind == "rack":
			title = tr("净盘") + " ×" + str(s.stock) if item == "" else Menu.ITEMS[item][0]
		else:
			title = Menu.MACHINES[m.kind][0] if item == "" else Menu.ITEMS[item][0]
		var duration:float=0.0
		if not home:
			duration=Menu.State.FoodRules.processing_duration(slot,Menu.rules(s.family)) if slot!=null else (Cooking.processing(s,m) if m.kind=="cleaner" else 0.0)
		if duration > 0:
			title = "%s %d%%" % [tr(Menu.MACHINES[m.kind][0]), int(100 * m.time / duration)]
		var working: bool = not home and not s.paused and s.phase == "open" and v.work_age < .20 and duration > 0
		var heating: bool = not home and not s.paused and s.phase == "open" and duration > 0
		if is_instance_valid(v.pizza_oven):
			v.pizza_oven.update_fire(Menu.item_id(m.item),s.elapsed,Menu.rules(s.family).bake_time+Menu.rules(s.family).burn_grace-m.time)
		if is_instance_valid(v.steam):
			v.steam.call("set_active",heating)
		if is_instance_valid(v.knife):
			v.knife.rotation.z = knife_rotation
		if is_instance_valid(v.stream):
			v.stream.visible = working
		if is_instance_valid(v.rinse):
			v.rinse.call("set_washing",working)
			var anchor = v.rinse.get_node("CleanOutputAnchor" if Menu.item_id(item) in Menu.State.RINSE_MAP.values() else "DirtyInputAnchor")
			v.item.position = v.root.to_local(anchor.global_position)
		if m.kind=="cleaner":
			if duration>0.0:
				title=tr("自动清扫中")+" %d%%"%int(100*clampf(m.time/duration,0,1))
			else:title=tr(Cooking.cleaner_status(s,m))
			if is_instance_valid(v.cleaner_lamp):
				v.cleaner_lamp.visible=heating
		if burning:
			if not v.has("flame"):
				v.flame = preload("res://assets/restaurant/PU_FAULT_FIRE.glb").instantiate()
				v.root.add_child(v.flame)
				v.flame.position = v.anchor + Vector3.UP * .075
				v.flame.scale = Vector3.ONE * 1.65
				v.flame.rotation_degrees.y = -90
				v.flame_base = v.flame.scale
				var smoke = preload("res://assets/equipment/seafood/effects/seafood_process_effect.tscn").instantiate()
				smoke.effect_type = 3
				smoke.position = v.anchor + Vector3.UP * .49
				v.root.add_child(smoke)
				v.fire_smoke = smoke
			var extinguished := clampf(m.time/Cooking.FIRE_WORK_TIME,0.0,1.0)
			# Flame moves even before anyone holds Work. The host's actual
			# suppression timer controls size, not the cosmetic animation.
			var flicker: float = s.elapsed*16.0 + i
			v.flame.scale = v.flame_base * Vector3(1.0+.07*sin(flicker*.73),(.99+.15*sin(flicker))*(1.0-.58*extinguished),1.0+.06*cos(flicker))
			v.fire_smoke.set_active(not home and not s.paused and s.phase == "open")
			title = tr("起火 · 灭火") + " %d%%" % int(100*extinguished)
		if m.get("pickup", false):
			title = "外带窗口"
		elif m.kind == "table" and s.get("reserved_table", -1) == i:
			title = tr("预约") + " %ds" % maxi(0, ceili(s.next))
		if m.kind == "table" or m.get("pickup",false):
			var guest_id: int = m.get("guest",-1)
			if guest_id >= 0 and guest_id < s.guests.size():
				var diner: Dictionary = s.guests[guest_id]
				match diner.state:
					"order": title = tr("点餐")
					"wait": title = tr(Menu.ITEMS[diner.dish][0]) + " · %ds" % maxi(0,ceili(diner.left))
					"ready": title = tr("已上菜")
		if m.kind == "grab" and m.level > 1:
			title += " · " + (tr("不过滤") if m.get("filter","") == "" else tr(Menu.ITEMS[m.filter][0]))
		if m.kind!="split":
			for port in v.ports:
				port.visible = not home and s.phase == "prep"
		if m.kind == "trash" and s.bin > 0:
			title = "垃圾 %d/5" % s.bin
		if not m.get("fire", false) and v.has("flame"):
			v.flame.hide()
			v.flame.queue_free()
			v.fire_smoke.set_active(false)
			v.fire_smoke.queue_free()
			v.erase("flame")
			v.erase("flame_base")
			v.erase("fire_smoke")
		if moving >= 0:
			title = "P%d 搬运" % (moving + 1)
		if slot!=null:
			v.item.show_slot(slot,-1,6)
		else:
			v.item.show_item(Menu.item_id(item),clampi(m.units,1,6) if item=="dirty" else 1)
		if m.kind=="rinse" and v.item.get_child_count() and v.item.get_child(0).has_method("set_carried"):
			v.item.get_child(0).call("set_carried",true)
		if v.catch:
			var offset := Menu.State.catch_offset(slot) * .28
			v.item.position=v.anchor+offset.rotated(Vector3.UP,m.rot*PI/2.0)
			if v.item.get_child_count() and v.item.get_child(0).has_method("set_carried"):
				v.item.get_child(0).call("set_carried",true)

		v.hint = tr(title)
		var ready_window:float=Tutorial.FryLesson.remaining(s,m)
		var ready_meter:bool=not home and ready_window>=0.0
		var processing := duration > 0 or burning or ready_meter
		var garnish = v.garnish
		if garnish and garnish.burner:
			garnish.burner.visible = heating or (not home and not s.paused and s.phase == "open" and (Menu.item_id(m.item) in Menu.State.FULL_POTS or Menu.item_id(m.item) in Menu.State.HOT))
		v.meter.visible = processing
		if processing:
			if ready_meter:
				# The same progress mesh now shrinks during the real safe
				# serving window. No extra geometry, timer or collision.
				v.meter.scale.x=clampf(ready_window/Menu.rules(s.family).burn_grace,.03,1.0)
				v.meter.material_override.albedo_color=Color("#ff786a") if ready_window<=4.0 else Color("#ffd36b")
			else:
				v.meter.scale.x = clampf(m.time / (Cooking.FIRE_WORK_TIME if burning else duration),.03,1.0)
				v.meter.material_override.albedo_color = Color("#ff875c") if burning else Color("#8ef1d8")
			v.meter.position.x = .54 * (v.meter.scale.x - 1)

	for dst in arrivals:
		var src: int = arrivals[dst]
		var source: Vector3 = stations[src].root.to_global(stations[src].anchor)
		stations[dst].item.glide_from(source,1.65,.14)

	if customers.size() > s.guests.size():
		clear_guests()
	var queue_leader: int = s.guests.find_custom(func(g):return g.state == "queue")
	for i in s.guests.size():
		var g = s.guests[i]
		var c := _guest_view(i,g)
		if g.state == "done":
			continue
		var waiting: bool = g.state == "wait"
		# A real 3D dish order exists only while the guest is waiting for it.
		# Queueing, walking, eating and leaving need no hidden food meshes.
		if is_instance_valid(c.ticket) and (not waiting or c.dish != g.dish):
			c.body.remove_child(c.ticket)
			c.ticket.queue_free()
			c.ticket = null
		if waiting and not is_instance_valid(c.ticket):
			c.ticket = Ticket.new(g.dish)
			c.body.add_child(c.ticket)
		c.dish = g.dish
		var pickup: int = g.get("pickup", -1)
		var seated = pickup < 0 and g.state in ["order", "wait", "ready", "eat"]
		var dest = guest_world(g.pos)
		var diff = dest - c.body.position
		var walking: bool = Vector2(diff.x,diff.z).length() > .04
		c.body.position = c.body.position.lerp(dest, minf(1, dt * 17))
		if seated:
			diff = Map.world(s.stations[g.table].cell) - dest
		elif pickup >= 0 and g.state in ["order", "wait"]:
			diff = Map.world(s.stations[pickup].cell) - dest
		elif g.state == "queue" and not walking:
			diff = Map.world(Vector2(Map.DOOR))-dest
		if diff.length() > .01:
			c.body.rotation.y = atan2(diff.x, diff.z)
		c.body.pose(seated, g.state == "eat", dt, walking and not seated and g.state in ["enter", "leave", "queue"])
		if is_instance_valid(c.ticket):
			c.ticket.rotation.y = -c.body.rotation.y
			c.ticket.show_order(true,g.left/g.limit)
		c.label.position.y = 2.96 if g.state == "wait" else 2.0
		c.label.modulate = Color("ff875c") if g.left < 15 else Color("ffedaf")
		var badge := guest_badge(g,TranslationServer.get_locale().begins_with("en"),i == queue_leader)
		if g.state == "ready":
			c.label.modulate = Color("7cecb0")
		_guest_badge(c.label,badge)
