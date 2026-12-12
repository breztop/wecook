extends Node2D

## Paints the sea, the hexagonal islands and the shift road under the level markers.
## Purely decorative: level_select.gd owns the walkable test with the same constants.

const SEA_TOP := Color(0.145098, 0.505882, 0.741176, 1)
const SEA_DEEP := Color(0.098039, 0.396078, 0.611765, 1)
const SHALLOW := Color(0.329412, 0.705882, 0.878431, 1)
const FOAM := Color(0.882353, 0.972549, 1, 0.85)
const WAVE := Color(1, 1, 1, 0.16)
const GLINT := Color(1, 1, 1, 0.34)

const ROAD_EDGE := Color(0.294118, 0.203922, 0.101961, 1)
const ROAD_DIRT := Color(0.784314, 0.67451, 0.435294, 1)
const ROAD := Color(0.960784, 0.803922, 0.372549, 1)
const ROAD_HI := Color(1, 0.913725, 0.611765, 1)
const DASH := Color(1, 0.980392, 0.925490, 0.55)

const LANE_HALF := 52.0
const ISLAND_RADIUS := 150.0
## Hex tile: centre to vertex. Sized so one island reads as ~5 tiles across.
const HEX := 26.0
## Fake extrusion under every tile, this is what sells the depth.
const DEPTH := 20.0

## One palette per stop, cycling. Edges are beaches, tops are the biome floor.
const BIOMES := [
	{
		"top": Color(0.435294, 0.745098, 0.333333, 1),
		"edge": Color(0.917647, 0.854902, 0.639216, 1),
		"side": Color(0.286275, 0.352941, 0.180392, 1),
		"line": Color(0.290196, 0.545098, 0.243137, 1),
	},
	{
		"top": Color(0.898039, 0.796078, 0.505882, 1),
		"edge": Color(0.94902, 0.901961, 0.717647, 1),
		"side": Color(0.556863, 0.415686, 0.223529, 1),
		"line": Color(0.760784, 0.639216, 0.376471, 1),
	},
	{
		"top": Color(0.760784, 0.898039, 0.956863, 1),
		"edge": Color(0.94902, 0.988235, 1, 1),
		"side": Color(0.34902, 0.478431, 0.545098, 1),
		"line": Color(0.588235, 0.780392, 0.862745, 1),
	},
	{
		"top": Color(0.560784, 0.72549, 0.415686, 1),
		"edge": Color(0.878431, 0.831373, 0.658824, 1),
		"side": Color(0.309804, 0.352941, 0.196078, 1),
		"line": Color(0.376471, 0.509804, 0.278431, 1),
	},
]

var slots: Array[Vector2] = []
var world_size := Vector2(2680.0, 1500.0)


func configure(points: Array[Vector2], span: Vector2) -> void:
	slots = points
	world_size = span
	queue_redraw()


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, world_size), SEA_TOP, true)
	_draw_waves()
	for index in slots.size():
		draw_circle(slots[index], ISLAND_RADIUS + 46.0, SHALLOW)
	for index in slots.size():
		draw_arc(slots[index], ISLAND_RADIUS + 26.0, 0.0, TAU, 76, FOAM, 5.0, true)
	_draw_reefs()
	for index in slots.size():
		_draw_island(slots[index], index)
	_draw_lane()
	for index in slots.size():
		_draw_props(slots[index], index)
	if not slots.is_empty():
		_draw_pier(slots[0])


func _draw_waves() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 9137
	for _i in 240:
		var at := Vector2(rng.randf_range(0.0, world_size.x), rng.randf_range(0.0, world_size.y))
		var radius := rng.randf_range(7.0, 30.0)
		draw_arc(at, radius, PI * 0.12, PI * 0.88, 10, WAVE, 2.0, true)
	for _i in 90:
		var at := Vector2(rng.randf_range(0.0, world_size.x), rng.randf_range(0.0, world_size.y))
		draw_line(at, at + Vector2(rng.randf_range(10.0, 24.0), 0.0), GLINT, 2.0, true)


## Scattered one-tile islets: shoals that make the open water feel charted.
func _draw_reefs() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 2277
	for index in 16:
		var at := Vector2(rng.randf_range(90.0, world_size.x - 90.0), rng.randf_range(90.0, world_size.y - 90.0))
		if _near_route(at, 190.0):
			continue
		var tiles := _hex_cluster(at, 2 + index % 3)
		for tile in tiles:
			draw_colored_polygon(_hex_points(tile + Vector2(0.0, DEPTH * 0.6), HEX * 0.72), Color(0.145098, 0.341176, 0.439216, 1))
		for tile in tiles:
			draw_colored_polygon(_hex_points(tile, HEX * 0.72), Color(0.219608, 0.435294, 0.521569, 1))


func _near_route(at: Vector2, margin: float) -> bool:
	for index in slots.size() - 1:
		var closest := Geometry2D.get_closest_point_to_segment(at, slots[index], slots[index + 1])
		if closest.distance_to(at) < margin:
			return true
	return false


func _hex_cluster(center: Vector2, count: int) -> Array[Vector2]:
	var out: Array[Vector2] = [center]
	var dirs: Array[Vector2] = [Vector2(1.0, 0.0), Vector2(-1.0, 0.0), Vector2(0.5, 1.0), Vector2(-0.5, -1.0), Vector2(0.5, -1.0)]
	for index in count - 1:
		out.append(center + dirs[index % dirs.size()] * _hex_width())
	return out


func _hex_width() -> float:
	return sqrt(3.0) * HEX


func _hex_points(center: Vector2, size: float) -> PackedVector2Array:
	var points := PackedVector2Array()
	for corner in 6:
		var angle := -PI * 0.5 + PI / 3.0 * float(corner)
		points.append(center + Vector2(cos(angle), sin(angle)) * size)
	return points


func _hex_outline(center: Vector2, size: float) -> PackedVector2Array:
	var points := _hex_points(center, size)
	points.append(points[0])
	return points


## Every tile whose centre falls inside the island disc. The ragged hex rim is
## deliberate: it is what gives the coastline its stepped edge.
func _island_tiles(center: Vector2) -> Array[Vector2]:
	var tiles: Array[Vector2] = []
	var width := _hex_width()
	var step := HEX * 1.5
	var rows := int(ceil(ISLAND_RADIUS / step)) + 1
	var cols := int(ceil(ISLAND_RADIUS / width)) + 1
	var row0 := int(floor((center.y - ISLAND_RADIUS) / step)) - 1
	var col0 := int(floor((center.x - ISLAND_RADIUS) / width)) - 1
	for row in range(row0 - 1, row0 + rows * 2 + 3):
		for col in range(col0 - 1, col0 + cols * 2 + 3):
			var at := Vector2(col * width + (width * 0.5 if row % 2 != 0 else 0.0), row * step)
			if at.distance_to(center) <= ISLAND_RADIUS:
				tiles.append(at)
	return tiles


func _draw_island(center: Vector2, index: int) -> void:
	var biome: Dictionary = BIOMES[index % BIOMES.size()]
	var tiles := _island_tiles(center)
	if tiles.is_empty():
		return
	for tile in tiles:
		draw_colored_polygon(_hex_points(tile + Vector2(0.0, DEPTH + 10.0), HEX), Color(0.03, 0.12, 0.18, 0.22))
	for tile in tiles:
		draw_colored_polygon(_hex_points(tile + Vector2(0.0, DEPTH), HEX), biome["side"])
	for tile in tiles:
		var band := tile.distance_to(center) / ISLAND_RADIUS
		var top: Color = biome["top"]
		var base_top: Color = biome["top"]
		if band > 0.78:
			top = biome["edge"]
		elif int(absf(tile.x) + absf(tile.y)) % 2 == 0:
			top = base_top.lightened(0.05)
		draw_colored_polygon(_hex_points(tile, HEX), top)
		draw_polyline(_hex_outline(tile, HEX - 0.8), biome["line"], 1.6, true)


## Props sit on the island shoulders, on the four diagonals: the road runs
## through the middle and the flag owns the space directly above the coin.
func _draw_props(center: Vector2, index: int) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 1301 + index * 37
	var spots: Array[Vector2] = [Vector2(-1.0, -1.0), Vector2(1.0, -1.0), Vector2(-1.0, 1.0), Vector2(1.0, 1.0)]
	for corner in spots.size():
		if (index + corner) % 3 == 2:
			continue
		var at := center + spots[corner].normalized() * rng.randf_range(98.0, 116.0)
		if at.distance_to(center) > ISLAND_RADIUS - 20.0:
			continue
		match (index + corner) % 3:
			0:
				_prop_tree(at, rng.randf_range(1.1, 1.4))
			1:
				_prop_rock(at, rng.randf_range(1.0, 1.3))
			_:
				_prop_bush(at, rng.randf_range(1.1, 1.4))


func _prop_shadow(at: Vector2, radius: float) -> void:
	draw_set_transform(at + Vector2(2.0, 8.0), 0.0, Vector2(1.0, 0.42))
	draw_circle(Vector2.ZERO, radius, Color(0.0, 0.0, 0.0, 0.2))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


func _prop_tree(at: Vector2, scale: float) -> void:
	_prop_shadow(at, 13.0 * scale)
	draw_rect(Rect2(at + Vector2(-2.5, -6.0) * scale, Vector2(5.0, 14.0) * scale), Color(0.392157, 0.278431, 0.176471, 1), true)
	draw_circle(at + Vector2(0.0, -12.0) * scale, 11.0 * scale, Color(0.247059, 0.556863, 0.266667, 1))
	draw_circle(at + Vector2(-7.0, -6.0) * scale, 8.0 * scale, Color(0.286275, 0.615686, 0.301961, 1))
	draw_circle(at + Vector2(7.0, -7.0) * scale, 7.5 * scale, Color(0.215686, 0.505882, 0.239216, 1))
	draw_circle(at + Vector2(2.0, -17.0) * scale, 6.0 * scale, Color(0.352941, 0.686275, 0.345098, 1))


func _prop_bush(at: Vector2, scale: float) -> void:
	_prop_shadow(at, 11.0 * scale)
	draw_circle(at + Vector2(-5.0, 0.0) * scale, 8.0 * scale, Color(0.396078, 0.678431, 0.309804, 1))
	draw_circle(at + Vector2(5.0, 1.0) * scale, 7.0 * scale, Color(0.333333, 0.603922, 0.270588, 1))
	draw_circle(at + Vector2(0.0, -5.0) * scale, 7.5 * scale, Color(0.454902, 0.741176, 0.352941, 1))


func _prop_rock(at: Vector2, scale: float) -> void:
	_prop_shadow(at, 11.0 * scale)
	var body := PackedVector2Array([
		at + Vector2(-10.0, 4.0) * scale,
		at + Vector2(-5.0, -7.0) * scale,
		at + Vector2(4.0, -8.0) * scale,
		at + Vector2(10.0, 3.0) * scale,
		at + Vector2(0.0, 7.0) * scale,
	])
	draw_colored_polygon(body, Color(0.521569, 0.545098, 0.564706, 1))
	draw_colored_polygon(PackedVector2Array([
		at + Vector2(-5.0, -7.0) * scale,
		at + Vector2(4.0, -8.0) * scale,
		at + Vector2(2.0, -2.0) * scale,
	]), Color(0.686275, 0.705882, 0.721569, 1))


func _draw_lane() -> void:
	if slots.is_empty():
		return
	if slots.size() == 1:
		draw_circle(slots[0], LANE_HALF * 2.0 + 12.0, SHALLOW)
		draw_circle(slots[0], LANE_HALF * 2.0, ROAD_DIRT)
		draw_circle(slots[0], LANE_HALF * 1.9, ROAD)
		return
	_road_layer(Color(0.09, 0.19, 0.25, 0.30), 108.0)
	_road_layer(ROAD_DIRT, 98.0)
	_road_layer(ROAD_EDGE, 84.0)
	_road_layer(ROAD, 76.0)
	_road_layer(ROAD_HI, 16.0)
	_draw_route_marks()


func _road_layer(color: Color, width: float) -> void:
	draw_polyline(slots, color, width, true)
	for point in slots:
		draw_circle(point, width * 0.5, color)


## White dashes down the middle, the way a real road reads at a glance.
func _draw_route_marks() -> void:
	for index in slots.size() - 1:
		var from := slots[index]
		var span := slots[index + 1] - from
		var length := span.length()
		var direction := span.normalized()
		var cursor := 34.0
		while cursor < length - 34.0:
			draw_line(from + direction * cursor, from + direction * (cursor + 20.0), DASH, 4.0, true)
			cursor += 52.0


## A little jetty and harbour hut west of the first stop: the shift map's front door.
func _draw_pier(point: Vector2) -> void:
	var from := point + Vector2(-ISLAND_RADIUS + 34.0, 34.0)
	var to := from + Vector2(-132.0, 28.0)
	draw_line(from, to, Color(0.435294, 0.329412, 0.219608, 1), 30.0, true)
	draw_line(from, to, Color(0.717647, 0.560784, 0.372549, 1), 24.0, true)
	for step in 5:
		var at := from.lerp(to, float(step) / 4.0) + Vector2(0.0, 10.0)
		draw_line(at, at + Vector2(0.0, 30.0), Color(0.396078, 0.317647, 0.235294, 1), 7.0, true)
	var hut := to + Vector2(-26.0, -28.0)
	_prop_shadow(hut + Vector2(0.0, 18.0), 26.0)
	draw_rect(Rect2(hut - Vector2(22.0, 2.0), Vector2(44.0, 32.0)), Color(0.952941, 0.898039, 0.780392, 1), true)
	draw_rect(Rect2(hut + Vector2(-22.0, 14.0), Vector2(44.0, 16.0)), Color(0.858824, 0.788235, 0.647059, 1), true)
	draw_colored_polygon(PackedVector2Array([
		hut + Vector2(-27.0, -2.0), hut + Vector2(27.0, -2.0), hut + Vector2(0.0, -30.0),
	]), Color(0.72549, 0.290196, 0.219608, 1))
	draw_rect(Rect2(hut + Vector2(-7.0, 8.0), Vector2(14.0, 22.0)), Color(0.376471, 0.243137, 0.176471, 1), true)
	draw_circle(hut + Vector2(0.0, -40.0), 4.5, Color(0.996078, 0.851, 0.439216, 1))
