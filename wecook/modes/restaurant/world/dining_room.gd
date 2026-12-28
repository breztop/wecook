extends Node3D
const Map = preload("res://modes/restaurant/levels/corner.gd")
const Menu = preload("res://modes/restaurant/data/menu.gd")
const View = preload("kitchen_item_view.gd")
const Ticket = preload("ticket.gd")
const Guest = preload("res://modes/restaurant/customers/guest.gd")
const Cook = preload("res://actors/cook.tscn")
const Shadow = preload("res://kitchen/world/contact_shadow.gd")
var camera = Camera3D.new()
var chefs = []
var marks = []
var stations = []
var customers = []
var revision = -1
var font = SystemFont.new()
const Layout = preload("res://modes/restaurant/building/layout.gd")
var home = true
var spills = Node3D.new()
var last_spills = []
var facade = Node3D.new()
var theme = -1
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
	label.outline_size = 14
	label.outline_modulate = Color("213237")
	label.modulate = tint
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.no_depth_test = true
	label.render_priority = 5
	parent.add_child(label)
	return label


func _ready():
	font.font_names = ["Noto Sans CJK SC", "Microsoft YaHei", "PingFang SC"]
	font.font_weight = 800
	add_child(camera)
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.current = true
	camera.rotation_degrees.x = -55
	var env = Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("334646")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("fff1df")
	env.ambient_light_energy = .72
	camera.environment = env
	var sun = DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-55, -34, 0)
	sun.light_color = Color("ffedd8")
	sun.light_energy = 1.16
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 38
	add_child(sun)
	box(self, Vector3(0, -.52, 0), Vector3(80, .25, 65), "496665")
	box(
		self,
		Vector3(0, -.3, 0),
		Vector3(20, .38, 15),
		"b3a491",
		preload("res://assets/restaurant/tex_terrazzo.png")
	)
	box(
		self,
		Vector3(0, -.08, -2.7),
		Vector3(15.6, .16, 5.4),
		"f5ede2",
		preload("res://assets/restaurant/tex_checker_tile.png")
	)
	box(
		self,
		Vector3(0, -.08, 2.7),
		Vector3(15.6, .16, 5.4),
		"ffe0b8",
		preload("res://assets/restaurant/tex_wood_planks.png")
	)
	box(self, Vector3(0, .93, -5.55), Vector3(16, 1.86, .3), "2b736d")
	box(self, Vector3(0, 1.9, -5.55), Vector3(16, .14, .4), "f3be77")
	for side in [-1, 1]:
		box(self, Vector3(side * 7.93, .37, 0), Vector3(.26, .74, 11), "2b736d")
		box(self, Vector3(side * 7.93, .79, 0), Vector3(.35, .12, 11), "f3be77")
		box(self, Vector3(side * 4.58, .18, 5.49), Vector3(6.78, .36, .18), "ac6247")
		barrier(self, Vector3(side * 8.04, 1, 0), Vector3(.48, 3, 12))
		barrier(self, Vector3(0, 1, side * 5.64), Vector3(16, 3, .48))
		View.model("THEME_CITY_LAMP", self, Vector3(9 * side, -.11, 4.9), 2.55)
		View.model("THEME_CITY_PLANTER", self, Vector3(2 * side, -.11, 6.05), 2.2)
		View.model("PLANT_B", self, Vector3(8.94 * side, -.11, -4), 3.4)
		View.model("THEME_CITY_POSTER", self, Vector3(6.65 * side, .39, -5.24), 2, 90)
		for z in [-1, 1, 3]:
			View.model("THEME_CITY_PLANTER", self, Vector3(8.88 * side, -.11, z), 2.65, 90)
		for x in range(2, 6):
			View.model("THEME_CITY_AWNING", self, Vector3(x * side * 1.32, 1.3, -5.92), 1.6)
	View.model("CLOCK", self, Vector3(0, 1.13, -5.32), 1.9)
	View.model("MENU_BOARD", self, Vector3(-3.27, -.11, 6.1), 2.3, 20)
	box(self, Vector3(0, -.045, 6.1), Vector3(2.2, .11, 1.3), "d8663c")
	barrier(self, Vector3(0, -.2, 0), Vector3(16, .4, 11))
	add_child(zone)
	add_child(spills)
	add_child(facade)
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
	revision = -1
	for i in 4:
		var actor = chefs[i]
		actor.visible = i < s.players or (home and i < 2)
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


func rebuild(s: Dictionary):
	for node in zone.get_children():
		zone.remove_child(node)
		node.queue_free()
	stations.clear()
	revision = s.revision
	for m in s.stations:
		var root = Node3D.new()
		zone.add_child(root)
		root.position = Map.world(m.cell)
		var kind = m.kind
		var height = .71
		var scale_factor = 2.0
		var base = 0.0
		if kind == "grill":
			View.model("COUNTER", root, Vector3.ZERO, 1.53, 90 * m.rot)
			base = .54
			height = .93
		elif kind == "table":
			scale_factor = 1.36
			height = 1.02
			if not m.get("detached", false):
				var seat = Map.world(Map.chair(m) - m.cell)
				View.model(
					"THEME_" + Layout.THEMES[s.theme] + "_CHAIR", root, seat, 1.63, 180 + 90 * m.rot
				)
				barrier(root, seat + Vector3.UP * .52, Vector3(.95, 1, .95))
		elif kind == "sink":
			height = .82
		elif kind == "washer":
			height = 1.0
		elif kind in Menu.sources:
			height = .53
		var id = Menu.MACHINES[kind][1]
		if kind == "chair":
			id = "THEME_" + Layout.THEMES[s.theme] + "_CHAIR"
			scale_factor = 1.63
		if m.level > 1:
			id += "_MK" + str(m.level)
		var center = Vector3.ZERO
		if kind == "pass":
			var offset = Map.world(Map.blocks(m)[1] - m.cell)
			barrier(root, offset + Vector3.UP * .56, Vector3(1.09, 1.12, 1.09))
			center = offset * .5
		if kind in Menu.Book.AUTO:
			var arrow = caption(root, .98, Color("fff093"))
			arrow.text = ["↓", "→", "↑", "←"][m.rot]
			arrow.position.x = .4
		var prop = View.model(id, root, Vector3.UP * base + center, scale_factor, 90 * m.rot)
		if (
			kind not in ["sink", "table", "counter", "grill", "raw", "bun", "cheese"]
			and kind not in Menu.sources
		):
			for mesh in prop.find_children("*", "MeshInstance3D", true, false):
				height = clampf(mesh.get_aabb().end.y * prop.scale.y, .16, 1.5)
				break
		root.add_child(Shadow.new(1.65, 1.65, 4))
		barrier(root, Vector3.UP * .56, Vector3(1.09, 1.12, 1.09))
		var item = View.new()
		root.add_child(item)
		item.position = center + Vector3.UP * height
		var steam = null
		if kind == "grill":
			steam = View.model("FX_STEAM_PUFF", root, Vector3(.34, 1.29, 0), 1.55)
		var label = caption(root, height + .61)
		stations.append({"root": root, "item": item, "label": label, "steam": steam})


func player_cells(s: Dictionary) -> Array:
	var cells = []
	for i in s.players:
		cells.append(Map.grid(chefs[i].position))
	return cells


# Include cells touched by a capsule at grid boundaries for both purchases and placement.
func occupied_by_chefs(s: Dictionary) -> Array:
	var cells = player_cells(s)
	for i in s.players:
		for offset in [Vector3.RIGHT, Vector3.LEFT, Vector3.BACK, Vector3.FORWARD]:
			cells.append(Map.grid(chefs[i].position + offset * .28))
	return cells


func aim(p: int, s: Dictionary) -> Dictionary:
	var chef = chefs[p]
	var dir = chef.facing
	var cell = Map.grid(chef.position + dir * 1.08)
	var best = -1
	var score = INF
	for i in s.stations.size():
		var machine = s.stations[i]
		var diff = Map.world(machine.cell) - chef.position
		if machine.kind == "pass":
			var other = Map.world(Map.blocks(machine)[1]) - chef.position
			if other.length() < diff.length():
				diff = other
		diff.y = 0
		var dot = diff.normalized().dot(dir)
		var rank = diff.length() - .85 * dot
		if dot > .44 and diff.length() < 1.73 and rank < score:
			score = rank
			best = i
	if best >= 0 and p < s.players and s.moving[p] < 0:
		cell = s.stations[best].cell
	return {"id": best, "cell": cell}


func draw(s: Dictionary, dt: float):
	var viewport = get_viewport().get_visible_rect().size
	camera.size = maxf(13.8, 23.8 * viewport.y / viewport.x)
	camera.position = Vector3(0, 16, 11.25)
	if home:
		camera.size = 10.4
		camera.position = Vector3(-2.9, 16, 12.25)
		camera.rotation_degrees = Vector3(-48, -12, 0)
		camera.position += Vector3(-2.45, 0, 2)
	else:
		camera.rotation_degrees = Vector3(-55, 0, 0)
	if theme != s.theme:
		theme = s.theme
		for node in facade.get_children():
			node.queue_free()
		for side in [-1, 1]:
			var prefix = "THEME_" + Layout.THEMES[theme] + "_"
			View.model(prefix + "SIGN", facade, Vector3(5.2 * side, 1.04, -5.15), 1.65, 90)
			View.model(prefix + "PLANTER", facade, Vector3(6.6 * side, -.09, 6.18), 2.7)
			View.model(prefix + "AWNING", facade, Vector3(1.2 * side, 1.28, -5.86), 1.7)
	if last_spills != s.spills:
		last_spills = s.spills.duplicate()
		for node in spills.get_children():
			node.queue_free()
		for cell in s.spills:
			box(spills, Map.world(cell) + Vector3.UP * .013, Vector3(.8, .023, .59), "935534")
	if revision != s.revision:
		rebuild(s)
	for i in 4:
		var actor = chefs[i]
		if i >= s.players or i in s.offline:
			marks[i].hide()
			previews[i].hide()
			actor.visible = home and i < 2
			continue
		actor.hand_view.display(s.hands[i])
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
			if proposal.kind == "pass":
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
		if m.kind in Menu.sources:
			item = m.kind
			title = Menu.ITEMS[item][0]
		elif m.kind == "rack":
			item = "plates" if s.stock > 0 else ""
			title = tr("净盘") + " ×" + str(s.stock)
		elif m.kind == "grill":
			v.steam.visible = item in ["meat", "burnt"]
			v.steam.position.y = 1.32 + .08 * sin(m.time * 5)
			match item:
				"raw":
					title = "煎制 %d%%" % int(m.time / Menu.COOK * 100)
				"meat":
					title = "熟！%.1f" % (Menu.BURN - m.time)
				"burnt":
					title = "焦了"
				_:
					title = "烤架"
		elif item == "dirty" and m.kind in ["washer", "sink"]:
			title = "清洗 %d%%" % int(100 * m.time / (Menu.AUTO if m.kind == "washer" else Menu.WASH))
		elif m.kind in ["washer", "sink", "trash"]:
			title = Menu.MACHINES[m.kind][0]
		if m.kind in Menu.Book.MACHINES and m.kind not in ["wall", "window", "chair", "decor"]:
			title = Menu.MACHINES[m.kind][0]
			if m.level > 1:
				title += " " + str(m.level)
			if m.item != "":
				title = Menu.ITEMS[m.item][0]
				if m.units > 1:
					title += " ×" + str(m.units)
		if m.kind == "grill" and item != "" and item not in ["raw", "burnt"]:
			title = Menu.ITEMS[item][0]
		if Menu.processes.get(m.kind, {}).has(item):
			title = (
				"%s %d%%" % [Menu.MACHINES[m.kind][0], int(m.time * 100 / Menu.Book.TIMES[m.kind])]
			)
		if m.get("fire", false):
			if not v.has("flame"):
				v.flame = View.model("FAULT_FIRE", v.root, Vector3.UP * 1.08, 1.65)
			v.flame.scale = Vector3.ONE * (1.42 + .22 * sin(m.time * 6))
			title = "起火！按住工作键"
		if m.kind in ["starter", "sweet"]:
			title = Menu.ITEMS[m.kind][0]
		if m.kind == "drink" and m.time > 0:
			title = "补充 %.1f" % m.time
		if m.kind == "trash" and s.bin > 0:
			title = "垃圾 %d/5" % s.bin
		if not m.get("fire", false) and v.has("flame"):
			v.flame.queue_free()
			v.erase("flame")
		if s.moving.has(i):
			title = "P%d 搬运" % (s.moving.find(i) + 1)
		v.item.display(item)
		v.label.text = tr(title) if not home else ""
		v.label.modulate = Color("ff9857") if item in ["burnt", "meat"] else Color.WHITE
	if customers.size() > s.guests.size():
		clear_guests()
	for i in s.guests.size():
		var g = s.guests[i]
		if customers.size() <= i:
			var body = Guest.new(i)
			add_child(body)
			body.position = Map.world(g.pos)
			var ticket = Ticket.new(g.dish)
			body.add_child(ticket)
			customers.append({"body": body, "label": caption(body, 2.0), "ticket": ticket})
		var c = customers[i]
		if c.get("dish", g.dish) != g.dish:
			c.ticket.queue_free()
			c.ticket = Ticket.new(g.dish)
			c.body.add_child(c.ticket)
		c.dish = g.dish
		c.body.visible = g.state != "done"
		if not c.body.visible:
			continue
		var seated = g.state in ["order", "wait", "ready", "eat"]
		var dest = Map.world(g.pos)
		var diff = dest - c.body.position
		c.body.position = c.body.position.lerp(dest, minf(1, dt * 17))
		if seated:
			diff = Map.world(s.stations[g.table].cell) - dest
		if diff.length() > .01:
			c.body.rotation.y = atan2(diff.x, diff.z)
		c.body.pose(seated, g.state == "eat", dt)
		c.ticket.rotation.y = -c.body.rotation.y
		c.ticket.show_order(g.state == "wait", g.left / g.limit)
		c.label.position.y = 2.96 if g.state == "wait" else 2.0
		c.label.modulate = Color("ff875c") if g.left < 15 else Color("ffedaf")
		match g.state:
			"order":
				c.label.text = (
					(
						"Order %d"
						if TranslationServer.get_locale().begins_with("en")
						else g.type + " 点餐 %d"
					)
					% ceili(g.left)
				)
			"wait":
				c.label.text = Menu.ITEMS[g.dish][0] + "  %d" % ceili(g.left)
			"queue":
				c.label.text = "排队 %d" % ceili(g.left)
			_:
				c.label.text = ""
