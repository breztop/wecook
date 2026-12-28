extends "res://ui/diorama.gd"

const EMBER := "res://assets/original/WC_CHEF_EMBER.glb"
const TIDE := "res://assets/original/WC_CHEF_TIDE.glb"
const RED := "e84a45"
const CREAM := "fff3cf"

@export var lobby := false
var paired := false
var chefs: Array[Node3D] = []
var clouds: Array[Node3D] = []
var elapsed := 0.0


var _models: Dictionary[String, PackedScene] = {}


func _model(path: String) -> PackedScene:
	if not _models.has(path):
		_models[path] = load(path)
	return _models[path]


func _ready() -> void:
	light_stage(3.05, 0.19, Vector3(0, 0.88, 0))
	_harbor()
	_stall()
	_counter()
	for i in 2:
		var x: float = [-1.835, 1.835][i] if lobby else [0.35, 1.76][i]
		var actor := prop(_model(EMBER if i == 0 else TIDE), Vector3(x, -0.45, 0),
				1.53 if lobby else (1.735 if i == 0 else 1.62), 0.16 if i == 0 else -0.25)
		chefs.append(actor)
		actor.get_node("ArmL").rotation.x = -1.0
		actor.get_node("ArmR").rotation.x = -1.0
	_models.clear()
	_process(0)


func _process(delta: float) -> void:
	elapsed += delta
	for i in chefs.size():
		var chef := chefs[i]
		var t := elapsed * 2.7 + i * 1.7
		var head: Node3D = chef.get_node("Head")
		chef.position.y = -0.45 + 0.021 * sin(t)
		head.rotation = Vector3(-0.115 + 0.035 * sin(t), 0.10 * cos(t * 0.55), 0.065 * cos(t))
		var arm: Node3D = chef.get_node("ArmL" if i == 0 else "ArmR")
		var wave := clampf((cos(elapsed * 1.52 + i * PI) + 0.15) * 2.0, 0, 1)
		if lobby and not paired:
			wave = 0.0
		arm.rotation.x = -0.98 - wave * 1.25
		arm.rotation.z = (-1 if i == 0 else 1) * wave * (0.6 + sin(t * 3) * 0.28)
	for cloud in clouds:
		cloud.position.x = wrapf(cloud.position.x + delta * 0.048, -3.6, 3.6)


func _harbor() -> void:
	sea(-1.42, 29)
	for i in 5:
		var cloud := Node3D.new()
		add_child(cloud)
		cloud.position = Vector3(-3.1 + 1.45 * i, -0.64 + 0.37 * (i % 2), -12)
		for j in 4:
			var puff := oval(cloud.position + Vector3((j - 1.5) * 0.21, 0, 0),
					Vector3(0.54, [0.17, 0.31, 0.43, 0.21][j], 0.33), "fffdf2")
			puff.reparent(cloud)
		clouds.append(cloud)
	for i in [-1, 1]:
		var x: float = 2.0 * i
		oval(Vector3(x, -1.44, -9), Vector3(3.65, 0.53, 2.12), "79c780")
		prop(_model("res://assets/map/LS_HOUSE_A.glb"), Vector3(x, -1.24, -9), 0.23, -i * 0.35)
		prop(_model("res://assets/map/LS_HOUSE_B.glb"), Vector3(x - i * 0.65, -1.24, -9.3), 0.17)
		prop(_model("res://assets/map/LS_TREE.glb"), Vector3(x + i * 0.5, -1.24, -9), 0.28)
		prop(_model("res://assets/map/LS_PINE.glb"), Vector3(x - i * 1.1, -1.33, -9.1), 0.19)
	prop(_model("res://assets/map/LS_WINDMILL.glb"), Vector3(-2.57, -1.2, -9.4), 0.17)
	prop(_model("res://assets/map/LS_PIER.glb"), Vector3(1.98, -1.64, -7.4), 0.49)
	# A painted railing separates the restaurant from the quay.
	for y in [-0.22, 0.12]:
		block(Vector3(0, y, -2.4), Vector3(6.2, 0.08, 0.11), "f7bb6d")
	for i in range(-6, 7):
		block(Vector3(i * 0.47, -0.20, -2.42), Vector3(0.055, 0.77, 0.055), "fcf5d4")


func _stall() -> void:
	for side in [-1, 1]:
		block(Vector3(side * 2.64, 0.9, -0.8), Vector3(0.16, 3.2, 0.18), "9f473a")
		prop(_model("res://assets/map/LS_DL_BCH_PALM.glb"), Vector3(side * 2.83, -0.72, -3), 0.83)
	# The scalloped canvas sits close to the lens. Keep it out of the key light.
	for i in range(-9, 10):
		var x: float = i * 0.327
		var y := 2.52 - 0.011 * x * x
		var color := RED if i % 2 else CREAM
		var panel := block(Vector3(x, y + 0.15, 1.39), Vector3(0.328, 0.30, 0.06), color)
		var hem := oval(Vector3(x, y, 1.39), Vector3(0.327, 0.31, 0.065), color)
		for piece in [panel, hem]:
			piece.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		if i % 2:
			var drop := 0.20 + 0.025 * cos(i)
			block(Vector3(x, y - 0.1, 1.32), Vector3(0.009, drop, 0.01), "773a35")
			drum(Vector3(x, y - drop, 1.32), Vector3(0.041, 0.05, 0.041), "84454a")
			oval(Vector3(x, y - drop - 0.051, 1.32), Vector3(0.075, 0.09, 0.075), "ffe174")


func _counter() -> void:
	block(Vector3(0, 0.05, 1.9), Vector3(5.7, 0.42, 2.72), "743039")
	for i in 8:
		block(Vector3(0, 0.285, 0.70 + i * 0.34), Vector3(5.7, 0.08, 0.331),
				["eaa15f", "f2af6f", "ec9955"][i % 3])
	block(Vector3(0, 0.25, 3.27), Vector3(5.7, 0.12, 0.07), "b65435")
	block(Vector3(0, 0.16, 3.27), Vector3(5.7, 0.035, 0.07), "ffb737")
	# Woven runner with two cream borders.
	block(Vector3(0.39, 0.33, 1.93), Vector3(1.56, 0.012, 2.71), "df4544")
	block(Vector3(0.39, 0.065, 3.32), Vector3(1.56, 0.56, 0.02), "df4544")
	for x in [-0.31, -0.26, 1.04, 1.09]:
		block(Vector3(x, 0.34, 1.93), Vector3(0.025, 0.01, 2.71), CREAM)
		block(Vector3(x, 0.065, 3.34), Vector3(0.025, 0.56, 0.01), CREAM)
	prop(_model("res://assets/dishes/burger/D_BURGER_COMPLETE_BURGER.tscn"), Vector3(0.39, 0.35, 1.96), 4.75, 0.34)
	prop(_model("res://assets/dishes/fried/D_FRIED_FRIES.tscn"), Vector3(1.74, 0.33, 1.67), 3.43, -0.4)
	prop(_model("res://assets/dishes/pizza/D_PIZZA_PEPPERONI_PIZZA.tscn"), Vector3(-1.36, 0.33, 2.48), 4.8)
	prop(_model("res://assets/ingredients/bottle/F_BOTTLE_KETCHUP_RAW.glb"), Vector3(2.45, 0.33, 1.32), 3.92)
	prop(_model("res://assets/ingredients/bottle/F_BOTTLE_MUSTARD_RAW.glb"), Vector3(2.23, 0.33, 1.99), 3.12)
	prop(_model("res://assets/furniture/props/P_PLANT.glb"), Vector3(-2.57, 0.33, 1.52), 1.64)
	for i in 3:
		prop(_model("res://assets/ingredients/bulb/F_BULB_TOMATO_RAW.glb"),
				Vector3(-2.62 + i * 0.21, 0.33, 2.51 + 0.31 * (i % 2)), 2.32, i)
