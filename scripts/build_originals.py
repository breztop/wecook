"""Rebuild the original wecook models with Blender 5.3 in background mode."""
from math import cos, sin, pi, radians
from pathlib import Path

import bpy
from mathutils import Vector

OUT = Path(__file__).resolve().parents[1] / "wecook/assets/original"
OUT.mkdir(parents=True, exist_ok=True)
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
    bpy.ops.export_scene.gltf(filepath=str(OUT / (code + ".glb")), export_format="GLB",
                              export_yup=True, export_animations=False, export_cameras=False)
    bpy.ops.object.select_all(action='SELECT')
    bpy.ops.object.delete(use_global=False)


def chef(fox):
    fur, dark, scarf = ("Apricot", "Cocoa", "Lagoon") if fox else ("Blueberry", "Navy", "Coral")
    # Double-breasted jacket, apron tied in a bow, brass buttons and neckerchief.
    lathe("Sugar", [(.18, .15, .13), (.21, .22, .18), (.36, .235, .193),
                    (.55, .212, .17), (.613, .14, .125)])
    lathe(scarf, [(.213, .216, .178), (.24, .236, .193), (.335, .241, .2), (.36, .238, .196)])
    oval(scarf, (0, -.17, .357), (.139, .044, .151))
    oval("Cream", (0, -.205, .33), (.087, .018, .056))
    oval(scarf, (0, 0, .567), (.231, .197, .067))
    oval("Gold", (0, -.198, .55), (.043, .031, .045))
    for sign in (-1, 1):
        oval(scarf, (.075 * sign, .191, .303), (.085, .037, .056), sign * 22)
        oval("Gold", (.147 * sign, -.136, .452), (.018, .015, .018))
    part("Jacket", (0, 0, .22))
    # Oversized head, inset eye masks, blush, muzzle, glints, ears and toque.
    oval(fur, (0, 0, .828), (.365, .299, .308), segments=32)
    for sign in (-1, 1):
        if fox:
            for color, r, y in [(fur, .113, -.012), ("Peach", .066, -.075)]:
                ear = lathe(color, [(0, r, r * .74), (.07, r * .9, r * .65),
                                    (.194, r * .28, r * .2), (.216, .009, .008)])
                ear.location = (sign * .237, y, .962)
                ear.rotation_euler.y = radians(sign * 24)
        else:
            oval(dark, (.27 * sign, 0, 1.005), (.12, .08, .125))
            oval("Peach", (.27 * sign, -.058, 1.005), (.074, .035, .08))
            oval(dark, (sign * .167, -.222, .828), (.159, .066, .101), sign * 14)
        oval("Cream", (.121 * sign, -.205, .735), (.177, .095, .112), -sign * 17)
        oval("Ink", (.138 * sign, -.281, .844), (.035, .025, .05))
        oval("Sugar", (.138 * sign - .008, -.304, .859), (.011, .006, .014), segments=12)
        oval("Peach", (.222 * sign, -.244, .766), (.049, .019, .021), sign * 8)
        oval("Cream", (.139 * sign, -.245, .943), (.052, .021, .018), sign * 12)
    oval("Cream", (0, -.287, .744), (.127, .083, .079))
    oval("Ink", (0, -.364, .78), (.043, .025, .027))
    # A recessed smile, highlights and tapered tufts read in the menu close-up.
    oval("Icing", (-.012, -.387, .79), (.009, .003, .005))
    oval("Cocoa", (0, -.366, .719), (.037, .008, .023))
    oval("Peach", (0, -.370, .709), (.024, .005, .011))
    for sign in (-1, 1):
        oval("Sugar", (.138 * sign + .009, -.304, .833), (.005, .004, .006), segments=12)
        for x, y, z in [(.052, -.361, .745), (.072, -.355, .737), (.061, -.357, .753)]:
            oval(dark, (sign * x, y, z), (.004, .004, .004), segments=12)
        for i in range(2):
            oval("Cream" if fox else dark, (sign * (.294 - i * .023), -.117, .761 - i * .039),
                 (.091 - i * .009, .045, .036), sign * (-12 - i * 13))
        for i in range(3):
            oval("Cream", (sign * (.22 + .014 * (i - 1)), -.262, .765), (.003, .003, .008), 23, 12)
    lathe("Sugar", [(1.021, .194, .174), (1.062, .214, .19), (1.21, .225, .20)])
    lathe(scarf, [(1.069, .216, .192), (1.116, .22, .197)])
    for i in range(7):
        t = i * 2 * pi / 7
        oval("Sugar", (.163 * cos(t), .142 * sin(t), 1.238), (.125, .124, .125))
    oval("Sugar", (0, 0, 1.289), (.218, .203, .135))
    oval("Gold", (0, -.199, 1.098), (.037, .014, .039))
    oval(scarf, (0, -.211, 1.098), (.024, .005, .026))
    oval("Gold", (0, -.216, 1.098), (.009, .004, .011))
    for i in range(-8, 9):
        t = i * .155
        seam = oval("Cream", (.219 * sin(t), -.196 * cos(t), 1.082), (.009, .002, .0025), segments=12)
        seam.rotation_euler.z = t
    part("Head", (0, 0, .59))
    for sign, side in [(-1, "L"), (1, "R")]:
        x = sign * .25
        oval("Sugar", (x, -.012, .437), (.083, .092, .137), -sign * 14)
        oval(scarf, (sign * .272, -.056, .377), (.085, .089, .055))
        oval(dark, (sign * .269, -.083, .328), (.088, .094, .082))
        oval(dark, (sign * .214, -.144, .343), (.041, .045, .047))
        part("Arm" + side, (sign * .197, 0, .519))
        x = sign * .121
        oval("Navy", (x, 0, .172), (.083, .087, .127))
        oval(dark, (x, -.037, .093), (.108, .154, .092))
        oval(scarf, (x, -.037, .044), (.109, .151, .033))
        part("Boot" + side, (x, 0, .225))
    for i in range(6):
        tone = (fur if i < 4 else "Cream") if fox else (dark if i % 2 else fur)
        oval(tone, (.062 * i, .167 + .048 * i, .242 + .009 * i * i), (.104, .112, .106), segments=16)
    part("Tail", (0, .17, .266))
    save("WC_CHEF_EMBER" if fox else "WC_CHEF_TIDE")


def peppers():
    lathe("Bell", [(0, .029, .029), (.009, .043, .042), (.06, .05, .049),
                   (.092, .054, .054), (.11, .048, .048), (.119, .032, .032),
                   (.111, .021, .021), (.101, .009, .009)], 4, .12, 48)
    lathe("Leaf", [(.104, .012, .012), (.116, .024, .024), (.12, .009, .009)], 5, .32)
    oval("Stem", (.004, 0, .13), (.009, .009, .021), 20)
    part("BellPepper")
    save("WC_PEPPER_RAW")
    for state, outer, inner in [("CUT", "Bell", "Flesh"), ("COOK", "Roast", "Flesh"), ("BURN", "Ash", "Crisp")]:
        for j in range(3):
            for i in range(3):
                x, y = .038 * (i - 1), .032 * (j - 1)
                h = .018 + .005 * ((i + j) % 2)
                tilt = 14 * (i - 1)
                oval(outer, (x, y, h), (.026, .018, h), tilt, 12)
                oval(inner, (x, y, 1.69 * h), (.019, .014, .007), tilt, 12)
                if state != "CUT":
                    oval("Ash" if state == "COOK" else "Ember", (x, y, 1.69 * h + .006), (.014, .003, .002), tilt, 12)
        part("PepperPieces")
        save("WC_PEPPER_" + state)


if __name__ == "__main__":
    bpy.ops.wm.read_factory_settings(use_empty=True)
    chef(True)
    chef(False)
    peppers()
