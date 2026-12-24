"""Run blender -b -t 4 -P scripts/build_food.py to rebuild food assets. Append -- burgers for burger ingredients only."""
from math import cos, sin, tau
from pathlib import Path
import sys

import bpy

sys.dont_write_bytecode = True
sys.path.insert(0, str(Path(__file__).resolve().parent))
import build_originals as kit

ROOT = Path(__file__).resolve().parents[1] / "wecook/assets"
kit.PALETTE.update(Porcelain="fffbeb", Rim="138c95", Pasta="ffd45b", Wheat="ffad2e",
                   Sauce="ec351b", Cherry="ff482c", Basil="53b535", Vein="b6de50",
                   Nori="154237", Olive="296448", Lustre="529770", Edge="0c2e2b")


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
    curve.materials.append(kit.material(tone))
    obj = bpy.data.objects.new(tone, curve)
    bpy.context.collection.objects.link(obj)


def bake(name):
    bpy.ops.object.select_all(action="SELECT")
    bpy.context.view_layer.objects.active = bpy.context.scene.objects[0]
    bpy.ops.object.convert(target="MESH")
    kit.part(name)


def plate():
    kit.lathe("Porcelain", [(z, r, r) for z, r in [
        (0, .082), (.006, .10), (.023, .147), (.029, .15), (.034, .146),
        (.035, .136), (.018, .104), (.014, .085)]], count=64)
    for r, z, radius in [(.142, .035, .0026), (.130, .032, .0012)]:
        strand("Rim", [(r*cos(t*tau/64), r*sin(t*tau/64), z) for t in range(64)], radius, True)
    bake("Porcelain")


def tomato_pasta():
    kit.OUT = ROOT / "dishes/pasta"
    plate()
    kit.oval("Wheat", (0, 0, .037), (.098, .098, .025), segments=32)
    # Offset, interwoven coils leave a wide band of noodles visible around the sauce.
    for j in range(13):
        points = []
        for k in range(48):
            t = tau*k/48
            r = .106 - .0036*j + .006*cos(3*t+j*1.7) + .004*sin(5*t+j)
            z = .027 + .0034*j + .005*sin(3*t+j*2.1)
            points.append((r*cos(t)+.005*sin(j), r*sin(t)+.005*cos(j), z))
        strand("Pasta" if j % 3 else "Wheat", points, .0056, True)
    kit.lathe("Sauce", [(.049,.06,.06),(.058,.081,.078),(.069,.065,.064),
                        (.075,.044,.045),(.076,.022,.02)], 7, .11, 56)
    for i in range(7):
        t = i*tau/7
        x, y = .06*cos(t), .06*sin(t)
        kit.oval("Cherry", (x,y,.07), (.021,.018,.014), segments=12)
        kit.oval("Peach", (x-.004,y-.004,.081), (.009,.005,.003), segments=10)
        for j in range(2):
            a = t + .27 + j*.14
            kit.oval("Cream", (.047*cos(a),.047*sin(a),.075), (.006,.003,.002), segments=8)
    for i in range(3):
        t = i*tau/3+.32
        leaf = kit.oval("Basil", (.022*cos(t),.022*sin(t),.087), (.031,.016,.008), -14, 12)
        leaf.rotation_euler.z = t
        strand("Vein", [(r*cos(t),r*sin(t),.089+.23*r) for r in (0,.02,.044)], .0016)
    bake("SpaghettiPomodoro")
    kit.save("D_PASTA_TOMATO_PASTA")


def nori():
    kit.OUT = ROOT / "ingredients/sheet"
    # Wavy edge and a broken gloss pattern keep the sheets legible from overhead.
    def point(i, j):
        return ((i-6)*.012, (j-5)*.012, .005+.0012*sin(i*2+j)+.001*cos(j*2.3-i)+.003*(abs(i-6)/6)**5)
    mesh = bpy.data.meshes.new("Nori")
    vertices = [point(i,j) for j in range(11) for i in range(13)]
    mesh.from_pydata(vertices, [], [(k,k+1,k+14,k+13) for k in range(130) if k%13 != 12])
    sheet = bpy.data.objects.new("Sheet", mesh)
    bpy.context.collection.objects.link(sheet)
    for tone in ["Nori", "Olive", "Lustre", "Edge"]:
        mesh.materials.append(kit.material(tone))
    for k, f in enumerate(mesh.polygons):
        f.material_index = 2 if k in [15,16,27,65,66,78,103] else int(k%12 in [2,3,7] or k%7==1)
    solid = sheet.modifiers.new("Edge", "SOLIDIFY")
    solid.thickness = .003
    solid.material_offset_rim = 3
    bake("RoastedNori")
    kit.save("F_SHEET_NORI_SEAWEED_RAW")


def burger_ingredients():
    kit.PALETTE.update(Crust="d46b20", Toast="eb8c30", Crumb="ffda87", Sesame="fff1bd",
                       Cheddar="ffb318", Hole="c76a0c", Slice="ffda47")
    kit.OUT = ROOT / "ingredients/sheet"
    for tone, profile in [
        ("Crust", [(0,.064),(.005,.079),(.016,.086),(.029,.087),(.033,.082)]),
        ("Crumb", [(.032,.082),(.036,.085),(.042,.085),(.045,.08)]),
        ("Toast", [(.043,.08),(.047,.089),(.057,.089),(.072,.082),(.085,.065),
                   (.094,.044),(.098,.022),(.099,.006)])]:
        kit.lathe(tone, [(z,r,r) for z,r in profile])
    for ring, (radius, height, count, slope) in enumerate([
            (.015,.099,3,6), (.038,.096,6,11), (.061,.088,9,23)]):
        for i in range(count):
            a = (i + .26 * ring) * tau / count
            seed = kit.oval("Sesame", (radius*cos(a), radius*sin(a), height),
                            (.007,.003,.0022), slope, segments=8)
            seed.rotation_euler.z = a + .6*sin(i*4.5)
    bake("SesameBun")
    kit.save("F_SHEET_SLICED_BUN_RAW")

    kit.OUT = ROOT / "ingredients/chunk"
    # A rounded wedge with shallow holes on both visible faces.
    outline = [(-.087,-.062),(.086,-.062),(.084,-.015),(.071,.032),(.047,.074),(.026,.088)]
    mesh = bpy.data.meshes.new("Wedge")
    mesh.from_pydata([(x,y,z) for z in (0,.084) for x,y in outline], [],
                     [tuple(reversed(range(6))), tuple(range(6,12))] +
                     [(i,(i+1)%6,(i+1)%6+6,i+6) for i in range(6)])
    wedge = bpy.data.objects.new("Cheddar", mesh)
    bpy.context.collection.objects.link(wedge)
    mesh.materials.append(kit.material("Cheddar"))
    bevel = wedge.modifiers.new("Soft edges", "BEVEL")
    bevel.width, bevel.segments = .006, 3
    for x,y,r in [(-.037,-.038,.010),(.008,-.012,.016),(.054,-.033,.012),(.03,.042,.009)]:
        kit.oval("Hole", (x,y,.084), (r,r,.0008), segments=12)
    for x,z,r in [(-.048,.048,.013),(.006,.025,.009),(.049,.054,.016)]:
        kit.oval("Hole", (x,-.062,z), (r,.0008,r), segments=12)
    bake("CheddarWedge")
    kit.save("F_CHUNK_CHEESE_RAW")

    for i in range(3):
        bpy.ops.mesh.primitive_cube_add(size=1, location=((i-1)*.019,(i-1)*.014,.007+i*.014))
        sheet = bpy.context.object
        sheet.scale = (.136,.128,.014)
        sheet.rotation_euler.z = (i-1)*.23
        bpy.ops.object.transform_apply(location=False, rotation=False, scale=True)
        sheet.data.materials.append(kit.material("Cheddar" if i == 1 else "Slice"))
        bevel = sheet.modifiers.new("Rounded corners", "BEVEL")
        bevel.width, bevel.segments = .004, 3
    bake("CheddarSlices")
    kit.save("F_CHUNK_CHEESE_CUT")


if __name__ == "__main__":
    bpy.ops.wm.read_factory_settings(use_empty=True)
    if "burgers" not in sys.argv:
        tomato_pasta()
        nori()
    burger_ingredients()
