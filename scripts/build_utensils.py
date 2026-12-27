"""Blender 5.3. Enamel pot and laminated cutting board with moving parts, in metres."""
import sys
from math import cos, sin, tau
from pathlib import Path

import bpy

sys.dont_write_bytecode = True
sys.path.insert(0, str(Path(__file__).resolve().parent))
import blender_kit as kit
from blender_kit import strand, block
from authoring_paths import stage_root

ROOT = stage_root()

kit.PALETTE.update(Enamel="8bafba", Inner="87929c", Lip="ede9dc", Iron="394451",
                   Gasket="52616a", Grip="aa4330", Stud="e6ba71", Cap="c2d3d6")


def profile(tone, rings):
    return kit.lathe(tone, [(z, r, r) for z, r in rings], count=40)


def rim(tone, z, radius, thickness):
    strand(tone, [(radius*cos(i*tau/40), radius*sin(i*tau/40), z)
                  for i in range(40)], thickness, True)


def group(name, pivot=(0, 0, 0)):
    bpy.ops.object.select_all(action='SELECT')
    bpy.context.view_layer.objects.active = bpy.context.scene.objects[0]
    bpy.ops.object.convert(target='MESH')
    kit.part(name, pivot)


def pot():
    # The last rings turn back down inside the wall to leave a real cavity.
    body = profile("Enamel", [(0,.156),(.006,.176),(.021,.198),(.04,.209),
                               (.203,.216),(.232,.221),(.244,.219),(.244,.201),
                               (.219,.197),(.052,.188),(.031,.171),(.029,.146)])
    body.data.materials.append(kit.material("Inner"))
    for face in body.data.polygons:
        if face.center.z > .025 and face.normal.dot(face.center.xy.to_3d()) <= 0:
            face.material_index = 1
    rim("Gasket", .024, .199, .006)
    rim("Lip", .239, .215, .013)
    rim("Gasket", .225, .216, .004)
    for side in (-1, 1):
        strand("Iron", [(side*x,y,.188) for x,y in [
            (.194,-.063),(.254,-.063),(.278,-.049),(.278,.049),(.254,.063),(.194,.063)]], .013)
        strand("Grip", [(side*.278,y,.188) for y in (-.053,.053)], .021)
        for y in (-.061,.061):
            kit.oval("Stud", (side*.185,y,.188), (.008,.012,.012), segments=10)
    group("K_POT_body")
    profile("Cap", [(.25,.207),(.254,.222),(.262,.219),(.269,.196),
                    (.291,.128),(.301,.062),(.302,.041)])
    rim("Lip", .259, .215, .008)
    rim("Gasket", .269, .19, .003)
    profile("Iron", [(.30,.041),(.308,.044),(.316,.026),(.33,.028)])
    kit.oval("Grip", (0,0,.34), (.058,.058,.026), segments=20)
    kit.oval("Stud", (0,0,.365), (.013,.013,.003), segments=10)
    for x in (-.032,0,.032):
        kit.oval("Iron", (x,.134,.289), (.008,.008,.003), segments=10)
    group("K_POT_lid", (0,-.219,.25))
    kit.save("K_POT")


def board():
    kit.PALETTE.update(Maple="e8c89b", Beech="e0b382", EndGrain="ab7e52",
                       JuiceGroove="be9064", Knife="d2e1e8", Tang="423b39")
    block("EndGrain", 0,0,.011,.25,.187,.011)
    for j in range(7):
        block("Beech" if j % 3 == 0 else "Maple", 0,(j-3)*.05,.023,.224,.025,.005)
    for side in (-1,1):
        block("EndGrain", side*.234,0,.023,.012,.175,.005)
        block("JuiceGroove", side*.21,0,.028,.002,.154,.0006)
        block("JuiceGroove", 0,side*.153,.028,.21,.002,.0006)
    group("K_CUTTING_BOARD_body")
    # Keep the grip clear of food at the centre of the chopping surface.
    block("Knife", -.097,.119,.041,.105,.034,.005)
    block("Lip", -.097,.087,.041,.101,.003,.004)
    block("Iron", .041,.119,.042,.044,.011,.005)
    block("Tang", .146,.119,.044,.078,.017,.012)
    block("Grip", .076,.119,.044,.009,.018,.012)
    for x in (.105,.187):
        kit.oval("Stud",(x,.119,.056),(.005,.005,.0018),segments=8)
    group("K_CUTTING_BOARD_knife", (.212,.119,.044))
    kit.save("K_CUTTING_BOARD")


if __name__ == "__main__":
    bpy.ops.wm.read_factory_settings(use_empty=True)
    kit.OUT = ROOT / "equipment/utensils"
    pot()
    board()
