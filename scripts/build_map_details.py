"""Blender 5.3: build a small, reusable kit for the hex world, in metres."""
import math
import runpy
from pathlib import Path
import sys

import bpy

sys.path.insert(0, str(Path(__file__).resolve().parent))
from authoring_paths import stage_root, destination
from mathutils import Matrix

ASSETS = Path(__file__).resolve().parents[1] / "wecook/assets"
OUT = stage_root() / "original/WC_MAP_DETAILS.glb"
bpy.ops.wm.read_factory_settings(use_empty=True)
materials = {}
parts = []


def paint(tone):
    if tone not in materials:
        mat = bpy.data.materials.new("Map_" + tone)
        mat.use_nodes = True
        shader = mat.node_tree.nodes["Principled BSDF"]
        shader.inputs["Base Color"].default_value = [
            ((c / 255 + .055) / 1.055) ** 2.4 for c in bytes.fromhex(tone)
        ] + [1]
        shader.inputs["Roughness"].default_value = .78
        materials[tone] = mat
    return materials[tone]


def finish(tone, bevel):
    obj = bpy.context.object
    obj.data.materials.append(paint(tone))
    bpy.ops.object.transform_apply(location=False, rotation=False, scale=True)
    if bevel:
        edge = obj.modifiers.new("Rolled edge", "BEVEL")
        edge.width = bevel
        edge.segments = 2
        edge.harden_normals = True
        bpy.ops.object.modifier_apply(modifier=edge.name)
    parts.append(obj)


def box(tone, pos, size, bevel, yaw=0):
    bpy.ops.mesh.primitive_cube_add(size=1, location=pos, rotation=(0, 0, yaw))
    bpy.context.object.scale = size
    finish(tone, bevel)


def disk(tone, pos, radius, height, bevel=0, sides=6):
    bpy.ops.mesh.primitive_cylinder_add(vertices=sides, radius=radius, depth=height, location=pos)
    finish(tone, bevel)


def source(asset, pos, scale, yaw):
    """Bake imported transforms so the assembled mesh uses one ground pivot."""
    bpy.ops.import_scene.gltf(filepath=str(ASSETS / "map" / (asset + ".glb")))
    nodes = list(bpy.context.selected_objects)
    transform = Matrix.Translation(pos) @ Matrix.Rotation(yaw, 4, "Z") @ Matrix.Scale(scale, 4)
    for obj in nodes:
        if obj.type == "MESH":
            world = obj.matrix_world.copy()
            # Imported copies share a palette. Keep only one surface per paint.
            for slot in obj.material_slots:
                name = slot.material.name.split(".")[0]
                slot.material = bpy.data.materials[name]
            obj.parent = None
            obj.matrix_world = transform @ world
            parts.append(obj)
    for obj in nodes:
        if obj.type == "EMPTY":
            bpy.data.objects.remove(obj, do_unlink=True)


def assemble(name):
    bpy.ops.object.select_all(action="DESELECT")
    for obj in parts:
        obj.select_set(True)
    bpy.context.view_layer.objects.active = parts[0]
    bpy.ops.object.join()
    obj = bpy.context.object
    bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
    obj.name = obj.data.name = name
    parts.clear()


# Three concentric hexagons and inset brass lane markers.
disk("394256", (0, 0, .012), 1.95, .052, .022)
disk("eab659", (0, 0, .041), 1.865, .028, .012)
disk("667387", (0, 0, .059), 1.768, .026, .012)
for i in range(6):
    a = math.tau * i / 6
    x, y = math.cos(a), math.sin(a)
    box("fff1bd", (1.36*x, 1.36*y, .073), (.072, .46, .006), .002, a)
    disk("495366", (1.57*x, 1.57*y, .073), .037, .009, sides=8)
assemble("Landing")

box("444655", (0, 0, .009), (.98, .206, .052), .014)
box("c8b08b", (0, 0, .041), (.955, .176, .063), .024)
assemble("Kerb")

for n, tone in enumerate(["c78046", "dc9553"]):
    box(tone, (0, 0, 0), (.395, 3.5, .17), .028)
    for side in [-1, 1]:
        disk("624336", (0, 1.42*side, .085), .054, .014, sides=8)
        disk("ddb573", (0, 1.42*side, .094), .032, .008)
    assemble("Plank" + str(n))

source("LS_ROCK", (0, 0, -.055), .72, .17)
source("LS_ROCK", (.48, -.25, -.035), .36, -.45)
source("LS_ROCK", (-.46, -.28, -.022), .24, .72)
assemble("Scree")

source("LS_PROP_BUSH", (-.12, .12, -.028), .59, -.12)
source("LS_PROP_FLOWER", (.21, -.15, -.012), .96, .48)
source("LS_ROCK", (-.35, -.18, -.018), .23, -.52)
for j in range(7):
    a = j * 2.4
    bpy.ops.mesh.primitive_cone_add(vertices=4, radius1=.044, radius2=.003,
                                    depth=.27, location=(.34+.14*math.cos(a), .08+.12*math.sin(a), .10),
                                    rotation=(.24, .3, a))
    finish("abc641" if j % 2 else "81ad3b", 0)
assemble("Meadow")

runpy.run_path(str(Path(__file__).with_name("map_landmarks.py")))

bpy.ops.export_scene.gltf(filepath=str(destination(OUT)), export_format="GLB", export_yup=True,
                          export_cameras=False, export_lights=False, export_animations=False)
