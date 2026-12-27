"""Blender 5.3. Rebuild WeCook's open bin and two-tile wash station."""
from math import cos, sin, pi
from pathlib import Path
import sys
import bpy

sys.path.insert(0, str(Path(__file__).resolve().parent))
from authoring_paths import stage_root, destination
from mathutils import Vector

OUT = stage_root() / "original"
bpy.ops.wm.read_factory_settings(use_empty=True)
# Vertex colours batch the enamel parts. Rubber has a separate matte finish.
paint = bpy.data.materials.new("Enamel")
paint.use_nodes = True
tree = paint.node_tree
shader = tree.nodes.get("Principled BSDF")
shader.inputs["Roughness"].default_value = .39
color = tree.nodes.new("ShaderNodeVertexColor")
color.layer_name = "Tint"
tree.links.new(color.outputs["Color"], shader.inputs["Base Color"])
INK, DARK, STEEL, SILVER, WHITE = "18263b", "354965", "7896ad", "c2dce3", "fff9df"
TEAL, MINT, DEEP = "56968d", "a5d4c0", "345c63"
RED, GOLD, YELLOW = "e44737", "ff9831", "ffdd66"
rubber = bpy.data.materials.new("Rubber")
rubber.use_nodes = True
matte = rubber.node_tree.nodes.get("Principled BSDF")
matte.inputs["Base Color"].default_value = (.009, .019, .044, 1)
matte.inputs["Roughness"].default_value = .84
parts = []


def mesh(tone, vertices, faces, smooth=False):
    data = bpy.data.meshes.new("Piece")
    data.from_pydata(vertices, [], faces)
    data.update()
    ob = bpy.data.objects.new("Piece", data)
    bpy.context.collection.objects.link(ob)
    data.materials.append(rubber if tone == INK else paint)
    tint = data.color_attributes.new(name="Tint", type="BYTE_COLOR", domain="POINT")
    rgba = [v/255 for v in bytes.fromhex(tone)] + [1]
    for v in tint.data:
        v.color_srgb = rgba
    for face in data.polygons:
        face.use_smooth = smooth
    parts.append(ob)
    return ob


def contour(w, d, r):
    for corner, (sx, sy) in enumerate(((1, 1), (-1, 1), (-1, -1), (1, -1))):
        for j in range(5):
            a = (corner + j / 4) * pi / 2
            yield sx*(w/2-r) + r*cos(a), sy*(d/2-r) + r*sin(a)


def shell(tone, xy, rings, closed=False):
    # A rounded rectangular profile with a continuous rim and optional cavity.
    x, y = xy
    verts = [(x+a, y+b, z) for z, w, d, r in rings for a, b in contour(w, d, r)]
    n = len(verts)
    faces = []
    for i in range(n if closed else n-20):
        j = i-19 if i%20 == 19 else i+1
        faces.append((i, j, (j+20)%n, (i+20)%n))
    if not closed:
        faces.extend([list(reversed(range(20))), list(range(n-20, n))])
    return mesh(tone, verts, faces, True)


def box(tone, xyz, size, r=.018, bevel=None):
    x, y, z = xyz
    w, d, h = size
    r = min(r, w*.48, d*.48)
    b = min(r*.85, h*.45, bevel if bevel is not None else .018)
    rings = []
    for side in [-1, 1]:
        for t in ([0, .3, 1] if side < 0 else [1, .3, 0]):
            u = b*(1-t)
            rings.append((z+side*(h*.5-b+(b if t==0 else .71*b if t<1 else 0)),
                          w-2*u, d-2*u, r-u))
    return shell(tone, (x, y), rings)


def tube(tone, p, q, r, n=12):
    a, b = Vector(p), Vector(q)
    axis = (b-a).normalized()
    u = axis.orthogonal().normalized() * r
    v = axis.cross(u)
    verts = [c+u*cos(i*2*pi/n)+v*sin(i*2*pi/n) for c in (a,b) for i in range(n)]
    faces = [(i, (i+1)%n, n+(i+1)%n, n+i) for i in range(n)]
    faces += [list(reversed(range(n))), list(range(n, 2*n))]
    ob = mesh(tone, verts, faces, True)
    for poly in ob.data.polygons[-2:]:
        poly.use_smooth = False
    return ob


def ball(tone, p, scale):
    x,y,z = p
    a,b,c = scale
    verts = []
    for j in range(9):
        lat = (j/8-.5)*pi
        for i in range(12):
            t = i*pi/6
            verts.append((x+a*cos(t)*cos(lat), y+b*sin(t)*cos(lat), z+c*sin(lat)))
    mesh(tone, verts, [(i, i-11 if i%12==11 else i+1, i+1 if i%12==11 else i+13, i+12)
                       for i in range(96)], True)


def bake(name, pivot=(0,0,0)):
    bpy.ops.object.select_all(action='DESELECT')
    for ob in parts:
        ob.select_set(True)
    bpy.context.view_layer.objects.active = parts[0]
    bpy.ops.object.join()
    obj = bpy.context.object
    obj.name = name
    bpy.context.scene.cursor.location = pivot
    bpy.ops.object.origin_set(type='ORIGIN_CURSOR')
    parts.clear()


def save(name):
    bpy.ops.export_scene.gltf(filepath=str(destination(OUT / (name + ".glb"))), export_format="GLB",
                              export_yup=True, export_animations=False, export_cameras=False)
    bpy.ops.object.select_all(action='SELECT')
    bpy.ops.object.delete(use_global=False)


def waste_bin():
    # Broad square collar over a recessed, olive-green container.
    box(INK, (0,0,.065), (1.015,1.015,.11), .046)
    shell("455e2e", (0,0), [(.09,.984,.984,.042),(.145,1.046,1.046,.046),
                            (.721,1.066,1.066,.046),(.735,.88,.88,.03),
                            (.144,.86,.86,.03)])
    shell("49371f", (0,0), [(.67,1.067,1.067,.045),(.692,1.114,1.114,.054),
                            (.752,1.114,1.114,.054),(.752,.89,.89,.03),
                            (.67,.89,.89,.03)], closed=True)
    shell("c5b598", (0,0), [(.73,1.095,1.095,.046),(.748,1.148,1.148,.058),
                            (.826,1.148,1.148,.058),(.853,1.101,1.101,.042),
                            (.853,.745,.745,.038),(.828,.677,.677,.024),
                            (.736,.677,.677,.024)], closed=True)
    shell("827055", (0,0), [(.74,.698,.698,.026),(.827,.677,.677,.024),
                             (.785,.646,.646,.023),(.736,.646,.646,.023)], closed=True)
    shell("473e2c", (0,0), [(.15,.808,.808,.026),(.78,.65,.65,.023),
                             (.739,.625,.625,.024),(.151,.614,.614,.025)], closed=True)
    box("322d22", (0,0,.15), (.818,.818,.04), .028)
    bake("Body")
    save("WC_PEDAL_BIN")


def wash_station():
    # One 2.36 x 1.18 unit cabinet, with centres at x=0 and x=1.18.
    box(INK, (.59,0,.10), (2.22,1.028,.20), .09)
    box(DEEP, (.59,0,.415), (2.302,1.103,.629), .09)
    for x in [0,1.18]:
        for side in [-1,1]:
            box(TEAL, (x,side*.552,.43), (1.052,.034,.52), .016)
            box(DEEP, (x,side*.565,.568), (.42,.045,.112))
            box(SILVER, (x,side*.58,.58), (.331,.019,.052))
        for y in [-.28,-.14,0,.14,.28]:
            box(TEAL, (-.557 if x == 0 else 1.737,y,.424), (.024,.057,.36))
    box(DARK, (.59,0,.724), (2.339,1.139,.082), .077)
    box(SILVER, (.59,0,.783), (2.356,1.178,.097), .085,.031)
    # Pressed stainless steel edge, dark bowl and pale blue water.
    shell(WHITE,(0,-.054),[(.828,1.104,.98,.17),(.853,1.103,.98,.17),
                            (.861,1.054,.934,.15),(.857,1.012,.892,.136),
                            (.83,.966,.846,.114)], True)
    box(DEEP, (0,-.054,.834), (1.008,.89,.011), .14)
    box("95d6e6", (0,-.054,.842), (.94,.818,.019), .134)
    for x,y,r in [(-.364,.18,.094),(-.29,.26,.079),(-.18,.264,.056),(.344,-.306,.083),
                  (.25,-.353,.048),(.384,-.202,.058),(-.34,-.31,.052),(.365,.205,.055)]:
        ball("d5ffff",(x,y,.859),(r,r,r*.83))
        ball(WHITE,(x-.018,y-.016,.859+r*.78),(.022,.018,.009))
    # Continuous backsplash, mixer taps and arched swivel neck.
    box(STEEL,(.59,.516,.874),(2.31,.122,.164),.047)
    box(SILVER,(.59,.514,.955),(2.295,.111,.034),.047)
    for x,tone in [(-.236,RED),(.236,"2786ed")]:
        tube(DARK,(x,.435,.88),(x,.435,.97),.092)
        tube(SILVER,(x,.435,.971),(x,.435,1.005),.082)
        tube(tone,(x,.435,1.005),(x,.435,1.024),.066)
    tube(DARK,(0,.438,.84),(0,.438,1.016),.107,20)
    tube(SILVER,(0,.438,1.016),(0,.438,1.232),.058,16)
    def arc(j):
        return (0,.25+.188*cos(j*pi/12),1.232+.188*sin(j*pi/12))
    for i in range(12):
        tube(SILVER,arc(i),arc(i+1),.058)
        ball(SILVER,arc(i),(.058,.058,.058))
    tube(STEEL,(0,.062,1.16),(0,.062,1.245),.078,20)
    tube(DARK,(0,.062,1.135),(0,.062,1.167),.068,20)
    # Parallel ribs over a dark draining tray and a folded tea towel.
    box(STEEL,(1.18,-.056,.84),(1.063,.974,.043),.088)
    for i in range(9):
        box("e3f1ed",(.732+i*.112,-.05,.876),(.066,.876,.043),.031)
    for y in [-.502,.392]:
        box(MINT,(1.18,y,.886),(1.02,.053,.072))
    box(GOLD,(.588,-.37,.867),(.125,.237,.055),.039)
    box("83bc46",(.588,-.37,.898),(.123,.233,.024),.04)
    box(RED,(1.448,-.55,.646),(.31,.061,.399))
    for z in [.502,.549]:
        box(WHITE,(1.448,-.583,z),(.307,.011,.023))
    for x,tone,h in [(.495,"61cf9f",.227),(.72,GOLD,.148)]:
        tube(tone,(x,.48,.963),(x,.48,.963+h),.09,16)
        tube(WHITE,(x,.48,.997),(x,.48,.963+h*.72),.092,16)
        tube(DARK,(x,.48,.963+h),(x,.48,1.025+h),.051)
        box(WHITE,(x,.445,1.03+h),(.065,.145,.035))
    bake("WashCabinet")
    tube("93f5ff",(0,.062,.844),(0,.062,1.14),.036)
    tube("e1ffff",(-.019,.034,.844),(-.019,.034,1.14),.009,8)
    bake("WaterStream",(0,.062,1.14))
    save("WC_WASH_STATION")


waste_bin()
if "--bin-only" not in sys.argv:
    wash_station()
