#!/usr/bin/env python3
"""Rebuild levels 38–42 from independent, structured plans.

Default is a read-only comparison; --write explicitly regenerates files.
No level is used as a template for another level.
"""
import argparse
import json
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1] / "wecook"
CONFIG = Path(__file__).with_name("bao_level_config.json")


def vector(kind, values):
    return f"{kind}({','.join(map(str, values))})"


def quoted(value):
    return json.dumps(value, ensure_ascii=False)


def scene(level, plan, assets):
    lines = [
        '[gd_scene format=3]', '',
        '[ext_resource type="Script" path="res://kitchen/world/kitchen.gd" id="session"]',
        '[ext_resource type="Script" path="res://kitchen/world/room_motion.gd" id="motion"]',
        '[ext_resource type="Script" path="res://levels/shared/chapter_deck.gd" id="deck"]',
        f'[ext_resource type="Resource" path="res://levels/level_{level}/level_{level}.tres" id="rules"]',
        '[ext_resource type="PackedScene" path="res://levels/bao_shop/bao_market_scenery.tscn" id="scenery"]',
        '[ext_resource type="PackedScene" path="res://actors/cook.tscn" id="cook"]',
    ]
    for asset in plan["assets"]:
        if asset == "pork":
            lines.append("")
        lines.append(f'[ext_resource type="PackedScene" path="res://kitchen/components/{assets[asset]}.tscn" id="{asset}"]')
    lines += [
        '[sub_resource type="Environment" id="world"]',
        'background_mode = 1',
        'background_color = ' + vector("Color", plan["background"]),
        'ambient_light_source = 2',
        'ambient_light_color = Color(0.91,0.88,0.79,1)',
        f'ambient_light_energy = {plan["ambient"]}',
        f'[node name="Kitchen{level}" type="Node3D"]',
        'script = ExtResource("session")',
        'level_rules = ExtResource("rules")',
        'bounds = ' + vector("Vector2", plan["bounds"]),
        '[node name="World" type="Node3D" parent="."]',
        '[node name="Environment" type="WorldEnvironment" parent="World"]',
        'environment = SubResource("world")',
        '[node name="Lighting" type="Node3D" parent="World"]',
        '[node name="Sun" type="DirectionalLight3D" parent="World/Lighting"]',
        'rotation = Vector3(-1.09,-0.55,0)', 'light_energy = 0.54',
        'shadow_enabled = true', 'directional_shadow_max_distance = 50.0',
        '[node name="Fill" type="DirectionalLight3D" parent="World/Lighting"]',
        'rotation = Vector3(-0.48,2.41,0)', 'light_energy = 0.15',
        '[node name="Camera" type="Camera3D" parent="World"]',
        'position = ' + vector("Vector3", plan["camera"]),
        'rotation = Vector3(-0.99,0,0)', 'fov = 31.0', 'current = true',
    ]
    for name, x in (("Spawn", -plan["spawn_x"]), ("Spawn2", plan["spawn_x"])):
        lines += [f'[node name="{name}" type="Marker3D" parent="World"]',
                  'position = ' + vector("Vector3", [x, .025, 0])]
    lines.append('[node name="Stations" type="Node3D" parent="World"]')
    station_ids = set()
    for name, asset, station_id, x, z in plan["stations"]:
        if station_id in station_ids or asset not in plan["assets"]:
            raise ValueError(f"Level {level}: duplicate station ID or missing asset: {station_id}")
        station_ids.add(station_id)
        lines += ["", f'[node name="{name}" parent="World/Stations" instance=ExtResource("{asset}")]',
                  'position = ' + vector("Vector3", [x, 0, z]), f'station_id = &"{station_id}"']
        if asset == "hatch":
            lines += ['pass_style = 0', 'pass_section = 0', 'station_label = "Serve"']
    if plan.get("space_before_motion"):
        lines.append("")
    lines += ['[node name="Motion" type="Node3D" parent="World"]', 'script = ExtResource("motion")',
              '[node name="BakeryStreet" parent="World/Motion" instance=ExtResource("scenery")]',
              'position = ' + vector("Vector3", plan["scenery_position"])]
    if "scenery_scale" in plan:
        lines.append('scale = ' + vector("Vector3", plan["scenery_scale"]))
    for name, position, width, height, paving in plan["decks"]:
        lines += [f'[node name="{name}" type="Node3D" parent="World/Motion"]',
                  'script = ExtResource("deck")']
        if position is not None:
            lines.append('position = ' + vector("Vector3", position))
        lines += ['tiles = ' + vector("Vector2i", [width, height]), f'paving = "{paving}"', 'style = 0']
    if light := plan.get("lantern"):
        lines += ['[node name="LanternWarm" type="OmniLight3D" parent="World"]',
                  'position = ' + vector("Vector3", light["position"]),
                  'light_color = ' + vector("Color", light["color"]),
                  f'light_energy = {light["energy"]}', f'omni_range = {light["range"]}']
    for name, number in (("Cook", 1), ("Cook2", 2)):
        lines += [f'[node name="{name}" parent="World" instance=ExtResource("cook")]',
                  f'cook_number = {number}']
    return "\n".join(lines) + "\n"


def rules(level, plan, recipes):
    lines = ['[gd_resource type="Resource" format=3]',
             '[ext_resource type="Script" path="res://kitchen/rules/kitchen_level.gd" id="rules"]',
             '[ext_resource type="Script" path="res://kitchen/rules/kitchen_recipe.gd" id="recipe"]',
             '[ext_resource type="Resource" path="res://levels/bao_shop/difficulty.tres" id="duo"]']
    for i, key in enumerate(plan["recipes"]):
        title, ingredients, mask, points = recipes[key]
        lines += [f'[sub_resource type="Resource" id="dish{i}"]', 'script = ExtResource("recipe")',
                  f'title = {quoted(title)}', f'ingredients = {quoted(ingredients)}',
                  f'components = {mask}', f'points = {points}']
    lines += ['[resource]', 'script = ExtResource("rules")', 'duo = ExtResource("duo")',
              f'duration = {plan["duration"]}']
    if plan.get("crimp_required"):
        lines.append('crimp_required = true')
    orders = plan["orders"]
    if any(not 0 <= i < len(plan["recipes"]) or not 0 <= t < plan["duration"] for t, i in orders):
        raise ValueError(f"Level {level}: invalid order schedule")
    if any(a[0] >= b[0] for a, b in zip(orders, orders[1:])):
        raise ValueError(f"Level {level}: order times must increase")
    lines += [f'ticket_lifetime = {plan["ticket_lifetime"]}', 'plate_stock = 4',
              'auto_plates = true', f'minimum_deliveries = {plan["minimum_deliveries"]}',
              'mix_time = 4.0', 'steam_time = 8.0', 'burn_grace = 24.0',
              'star_scores = Vector3i(' + ', '.join(map(str, plan["star_scores"])) + ')',
              'recipes = Array[ExtResource("recipe")]([' + ', '.join(
                  f'SubResource("dish{i}")' for i in range(len(plan["recipes"]))) + '])',
              'order_schedule = Array[Vector2i]([' + ', '.join(
                  f'Vector2i({t}, {i})' for t, i in orders) + '])']
    return "\n".join(lines) + "\n"


def main():
    data = json.loads(CONFIG.read_text(encoding="utf-8"))
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("levels", metavar="LEVEL", type=int, nargs="*", help="default: all configured levels")
    parser.add_argument("--write", action="store_true", help="explicitly write generated level files")
    parser.add_argument("--root", type=Path, default=ROOT, help="Godot project or temporary output directory")
    args = parser.parse_args()
    selected = args.levels or [int(level) for level in data["levels"]]
    invalid = set(map(str, selected)) - data["levels"].keys()
    if invalid:
        parser.error("unknown levels: " + ", ".join(sorted(invalid)))
    outputs = {}
    for level in selected:
        plan = data["levels"][str(level)]
        path = args.root / "levels" / f"level_{level}"
        outputs[path / "kitchen.tscn"] = scene(level, plan, data["station_assets"]).encode("utf-8")
        outputs[path / f"level_{level}.tres"] = rules(level, plan, data["recipes"]).encode("utf-8")
    differences = [p for p, contents in outputs.items() if not p.is_file() or p.read_bytes() != contents]
    if args.write:
        for path in differences:
            path.parent.mkdir(parents=True, exist_ok=True)
            path.write_bytes(outputs[path])
        print(f"{len(outputs)} files generated; {len(differences)} changed.")
        return 0
    for path in differences:
        print(f"DIFF: {path}")
    print(f"{len(outputs) - len(differences)}/{len(outputs)} files match.")
    return int(bool(differences))


if __name__ == "__main__":
    raise SystemExit(main())
