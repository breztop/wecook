extends Node3D
const Map = preload("res://modes/restaurant/levels/corner.gd")
const Menu = preload("res://modes/restaurant/data/menu.gd")
const Cooking = preload("res://modes/restaurant/rules/cooking.gd")
const View = preload("kitchen_item_view.gd")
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
var food_plan_key: Array = []
var station_art := StationArt.new()
var view_camera := ViewCamera.new()
var camera = Camera3D.new()
var chefs = []
var marks = []
var stations = []
var customers = []
var revision = -1
var _aim_cache := {}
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
		chef.get_node("Avatar/HandAnchor").set_script(View)
		chef.get_node("Avatar/HandAnchor").carried = true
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
		actor.hand_view.display("")
		marks[i].hide()
	clear_guests()
	rebuild(s)
	draw(s, 0.0)


func clear_guests():
	for c in customers:
		c.body.queue_free()
	customers.clear()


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
	item.oven = is_instance_valid(pizza_oven)
	var base_anchor: Vector3 = item.position
	var steam = null
	if kind in ["grill","stove","fryer","steam","soup","seafood_grill","griddle"]:
		steam = preload("res://assets/equipment/seafood/effects/seafood_process_effect.tscn").instantiate()
		steam.effect_type = 0 if kind in ["stove","steam","soup"] else 1
		steam.position = item.position + Vector3.UP*.055
		root.add_child(steam)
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
	return {"root":root, "item":item, "anchor":base_anchor, "ports":ports, "pizza_oven":pizza_oven, "steam":steam, "rinse":rinse, "knife":knife, "stream":stream, "last_time":0.0, "last_item":"", "work_age":INF, "meter":meter, "hint":"", "visual_key":key}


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
		actor.hand_view.display("")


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

# Both local selection and authoritative validation use this same footprint.
# For dual-cell counters and sinks, approach either side of the real model.
static func _target_diff(pos: Vector3, machine: Dictionary) -> Vector3:
	var diff := Map.world(machine.cell)-pos
	if machine.kind in ["pass","sink"]:
		var other := Map.world(Map.blocks(machine)[1])-pos
		if other.length_squared() < diff.length_squared(): diff=other
	diff.y=0.0
	return diff


# Client explicitly supplies the highlighted id. The host does not need its
# current best-ranked neighbour to be identical after network/prediction drift.
# It still validates distance and facing against its authoritative position.
func can_reach(p: int, id: int, s: Dictionary) -> bool:
	if id < 0 or id >= s.stations.size() or p < 0 or p >= s.players: return false
	var chef=chefs[p]
	var diff:=_target_diff(chef.position,s.stations[id])
	return diff.length() < 1.88 and diff.normalized().dot(chef.facing) > .35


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


func _scan_aim(p: int, s: Dictionary) -> Dictionary:
	var chef = chefs[p]
	var dir = chef.facing
	var cell = Map.grid(chef.position + dir * 1.08)
	var best = -1
	var score = INF
	for i in s.stations.size():
		var diff := _target_diff(chef.position,s.stations[i])
		var length_sq := diff.length_squared()
		if length_sq >= 1.73*1.73 or length_sq <= 0.0:
			continue
		var distance := sqrt(length_sq)
		var dot: float = diff.dot(dir)/distance
		var rank := distance - .85 * dot
		if dot > .44 and rank < score:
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


func draw(s: Dictionary, dt: float):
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
	for i in 4:
		var actor = chefs[i]
		if i >= s.players or i in s.offline:
			marks[i].hide()
			previews[i].hide()
			_set_chef_present(actor, home and i < 2)
			continue
		_set_chef_present(actor, true)
		actor.hand_view.display(s.hands[i],s.hand_units[i])
		actor.celebrating = s.phase == "won"
		var target = aim(i, s)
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
			var valid = Map.fits(s.stations, proposal, s.moving[i])
			for cell in occupied_by_chefs(s):
				if Map.blocks(proposal).has(cell):
					valid = false
			for tile in preview.get_children():
				tile.material_override.albedo_color = (
					Color("58ecac99") if valid else Color("ff604ca0")
				)
	for i in stations.size():
		var v = stations[i]
		var m = s.stations[i]
		var item = m.item
		var title = ""
		if m.kind in Menu.sources and Menu.MACHINES[m.kind][1] == "CRATE":
			item = m.kind
			title = Menu.ITEMS[item][0]
		elif Cooking.kind_of(m.kind) == Menu.K.CATCH:
			title = Menu.ITEMS[m.kind][0] if item != "" else tr("等待补充")
		elif m.kind == "rack":
			title = tr("净盘") + " ×" + str(s.stock) if item == "" else Menu.ITEMS[item][0]
		else:
			title = Menu.MACHINES[m.kind][0] if item == "" else Menu.ITEMS[item][0]
		var duration := Cooking.processing(s,m) if not home else 0.0
		if duration > 0:
			title = "%s %d%%" % [tr(Menu.MACHINES[m.kind][0]), int(100 * m.time / duration)]
		# Replicated station time indicates actual work. Brief hysteresis bridges
		# the 20 Hz guest snapshots, but released work stops animating.
		if m.time > v.last_time or (m.item != v.last_item and m.time > 0):
			v.work_age = 0.0
		else:
			v.work_age += dt
		v.last_time = m.time
		v.last_item = m.item
		var working: bool = not home and not s.paused and s.phase == "open" and v.work_age < .20 and duration > 0
		var heating: bool = not home and not s.paused and s.phase == "open" and duration > 0
		if is_instance_valid(v.pizza_oven):
			v.pizza_oven.update_fire(Menu.item_id(m.item),s.elapsed,Menu.rules(s.family).bake_time+Menu.rules(s.family).burn_grace-m.time)
		if is_instance_valid(v.steam):
			v.steam.call("set_active",heating)
		if is_instance_valid(v.knife):
			v.knife.rotation.z = -absf(sin(m.time*13.0))*.52 if working else 0.0
		if is_instance_valid(v.stream):
			v.stream.visible = working
		if is_instance_valid(v.rinse):
			v.rinse.call("set_washing",working)
			var anchor = v.rinse.get_node("CleanOutputAnchor" if Menu.item_id(item) in Menu.State.RINSE_MAP.values() else "DirtyInputAnchor")
			v.item.position = v.root.to_local(anchor.global_position)
		var burning: bool = m.get("fire",false)
		if burning:
			if not v.has("flame"):
				v.flame = View.model("FAULT_FIRE", v.root, v.anchor + Vector3.UP * .075, 1.65)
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
		if s.moving.has(i):
			title = "P%d 搬运" % (s.moving.find(i) + 1)
		if m.kind == "rack":
			v.item.display_plates(s.stock,m.item)
		elif Menu.MACHINES[m.kind][1] != "CRATE":
			v.item.display(item,m.units)
			if m.kind == "rinse" and v.item.get_child_count() and v.item.get_child(0).has_method("set_carried"):
				v.item.get_child(0).call("set_carried",true)
			if Cooking.kind_of(m.kind) == Menu.K.CATCH:
				var offset := Menu.State.catch_offset(Cooking.slot_for(s,m)) * .28
				v.item.position = v.anchor + offset.rotated(Vector3.UP,m.rot*PI/2.0)
				if v.item.get_child_count() and v.item.get_child(0).has_method("set_carried"):
					v.item.get_child(0).call("set_carried",true)
		v.hint = tr(title)
		var processing := duration > 0 or burning
		var garnish = v.root.get_node_or_null("CoopVisual/CoopTrim")
		if garnish and garnish.burner:
			garnish.burner.visible = heating or (not home and not s.paused and s.phase == "open" and (Menu.item_id(m.item) in Menu.State.FULL_POTS or Menu.item_id(m.item) in Menu.State.HOT))
		v.meter.visible = processing
		if processing:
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
		if customers.size() <= i:
			var body = Guest.instantiate()
			add_child(body)
			body.setup(i)
			body.position = guest_world(g.pos)
			customers.append({"body":body,"label":caption(body,2.0),"ticket":null,"dish":""})
		var c = customers[i]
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
		c.body.visible = g.state != "done"
		if not c.body.visible:
			continue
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
