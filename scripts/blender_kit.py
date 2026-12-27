"""Reusable Blender mesh/material building blocks, separate from one-off assets."""
from math import cos, sin, pi, radians
import bpy
from authoring_paths import stage_root, destination

OUT = stage_root() / "original"

PALETTE = {
    "Cocoa": "412534", "Ink": "202037", "Cream": "fff1cb", "Sugar": "fffcf5",
    "Apricot": "ef7339", "Peach": "ff9673", "Navy": "24365b", "Blueberry": "637db0",
    "Lagoon": "16c1b2", "Coral": "f85849", "Gold": "ffb832", "Icing": "bad6ee",
    "Bell": "e43426", "Flesh": "ff8343", "Leaf": "58a638", "Stem": "8bcd46",
    "Roast": "be4219", "Crisp": "7a2d1d", "Ash": "392635", "Ember": "fe6937",
}
MATS = {}


def material(name):
    if name not in MATS:
        mat = bpy.data.materials.new(name)
        mat.diffuse_color = [((v / 255 + .055) / 1.055) ** 2.4 for v in bytes.fromhex(PALETTE[name])] + [1]
        mat.roughness = .37 if name in ("Bell", "Ink", "Gold") else .68
        # glTF reads the Principled shader, not the viewport display swatch.
        mat.use_nodes = True
        shader = mat.node_tree.nodes.get("Principled BSDF")
        shader.inputs["Base Color"].default_value = mat.diffuse_color
        shader.inputs["Roughness"].default_value = mat.roughness
        MATS[name] = mat
    return MATS[name]


def paint(obj, tone):
    obj.data.materials.append(material(tone))
    for f in obj.data.polygons:
        f.use_smooth = True
    return obj


def oval(tone, pos, radii, tilt=0, segments=20):
    bpy.ops.mesh.primitive_uv_sphere_add(segments=segments, ring_count=12, location=pos)
    obj = paint(bpy.context.object, tone)
    obj.scale = radii
    obj.rotation_euler.y = radians(tilt)
    return obj


def lathe(tone, rings, lobes=0, depth=0, count=32):
    verts, faces = [], []
    for j, (z, rx, ry) in enumerate(rings):
        for i in range(count):
            theta = i * 2 * pi / count
            bump = 1 + depth * cos(lobes * theta)
            verts.append((rx * cos(theta) * bump, ry * sin(theta) * bump, z))
            if j:
                a = (j - 1) * count + i
                b = (j - 1) * count + (i + 1) % count
                faces.append((a, b, b + count, a + count))
    faces += [list(reversed(range(count))), list(range(len(verts) - count, len(verts)))]
    mesh = bpy.data.meshes.new(tone)
    mesh.from_pydata(verts, [], faces)
    mesh.update()
    obj = bpy.data.objects.new(tone, mesh)
    bpy.context.collection.objects.link(obj)
    return paint(obj, tone)


def part(name, pivot=(0, 0, 0)):
    # Bake each rigid group into one mesh while retaining its local animation pivot.
    bpy.ops.object.select_all(action='DESELECT')
    loose = [o for o in bpy.context.scene.objects if o.type == 'MESH' and not o.get("baked")]
    for o in loose:
        o.select_set(True)
    bpy.context.view_layer.objects.active = loose[0]
    bpy.ops.object.join()
    obj = bpy.context.object
    bpy.ops.object.transform_apply(location=False, rotation=True, scale=True)
    bpy.context.scene.cursor.location = pivot
    bpy.ops.object.origin_set(type='ORIGIN_CURSOR')
    obj.name = name
    obj["baked"] = True


def save(code):
    bpy.ops.export_scene.gltf(filepath=str(destination(OUT / (code + ".glb"))), export_format="GLB",
                              export_yup=True, export_animations=False, export_cameras=False)
    bpy.ops.object.select_all(action='SELECT')
    bpy.ops.object.delete(use_global=False)


def strand(tone, points, radius, closed=False):
    curve = bpy.data.curves.new(tone, "CURVE")
    curve.dimensions = "3D"
    curve.bevel_depth = radius
    curve.bevel_resolution = 1
    curve.use_fill_caps = True
    line = curve.splines.new("POLY")
    line.points.add(len(points) - 1)
    for pt, pos in zip(line.points, points):
        pt.co = (*pos, 1)
    line.use_cyclic_u = closed
    curve.materials.append(material(tone))
    obj = bpy.data.objects.new(tone, curve)
    bpy.context.collection.objects.link(obj)


def block(tone, x, y, z, a, b, c, angle=0):
    bpy.ops.mesh.primitive_cube_add(size=2, location=(x, y, z))
    obj = bpy.context.object
    obj.scale = (a, b, c)
    bpy.ops.object.transform_apply(location=False, rotation=False, scale=True)
    obj.rotation_euler.z = angle
    obj.data.materials.append(material(tone))
    bevel = obj.modifiers.new("Soft edges", "BEVEL")
    bevel.width = min(a, b, c) * .64
    bevel.segments = 3
    return obj
