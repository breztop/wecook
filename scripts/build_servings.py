"""Rebuild the plated dishes and prepared portions with Blender in background mode."""
from math import cos, sin, tau
from pathlib import Path
import sys

import bpy
from mathutils import Vector

sys.dont_write_bytecode = True
sys.path.insert(0, str(Path(__file__).resolve().parent))
from build_food import ROOT, bake, kit, plate, strand

kit.PALETTE.update(Ivory="ecd5a3", Seed="f3ebbb", Salmon="ff6543", Prawn="ff6651", Shell="d52f24", Blush="ffb598",
                   Marbling="ffe5bf", Rice="fff6da", Grain="eac58e", Cucumber="a3df40",
                   Beef="b32e3a", Grilled="994323", Sear="57272a", Cap="ba6737",
                   Gills="73392a", Lettuce="8ed333", Toast="cd7532", Crumb="f99724", Poultry="ff9b85", Skin="ffce9c", Fat="fff2c5")


def oval(tone, x, y, z, a, b, c, angle=0):
    obj = kit.oval(tone, (x, y, z), (a, b, c), segments=10)
    obj.rotation_euler.z = angle
    return obj


def block(tone, x, y, z, a, b, c, angle=0):
    bpy.ops.mesh.primitive_cube_add(size=2, location=(x, y, z))
    obj = bpy.context.object
    obj.scale = (a, b, c)
    bpy.ops.object.transform_apply(location=False, rotation=False, scale=True)
    obj.rotation_euler.z = angle
    obj.data.materials.append(kit.material(tone))
    bevel = obj.modifiers.new("Soft edges", "BEVEL")
    bevel.width = min(a, b, c) * .64
    bevel.segments = 3
    return obj


def fish(x, y, z, angle, cooked=False, size=1):
    block("Peach" if cooked else "Salmon", x, y, z, .034*size, .061*size, .019*size, angle)
    for j in (-1, 0, 1):
        pts = []
        for u in (-.027, 0, .027):
            v = .027*j + abs(u)*.41
            pts.append((x+size*(u*cos(angle)-v*sin(angle)),
                        y+size*(v*cos(angle)+u*sin(angle)), z+.018*size))
        strand("Roast" if cooked else "Marbling", pts, .0036*size)


def shrimp(x, y, z, turn, cooked=False, size=1):
    # Taper the segmented body around a crescent, then split the tail fan.
    for j in range(8):
        a = turn + j*.51
        r = (.024-.0018*j)*size
        px, py = x+.041*size*cos(a), y+.041*size*sin(a)
        oval(("Apricot" if cooked else "Prawn") if j % 2 == 0 else
             ("Cream" if cooked else "Blush"), px, py, z, r, .014*size, r*1.16, a)
    for side in (-1, 1):
        h = a+tau/4+side*.54
        oval("Shell", px+.017*size*cos(h), py+.017*size*sin(h), z,
             .022*size, .010*size, .008*size, h)


def meat(x, y, z, angle, cooked):
    block("Grilled" if cooked else "Beef", x, y, z, .047, .027, .018, angle)
    for j in (-1, 0, 1):
        block("Sear" if cooked else "Blush", x+.021*j*cos(angle), y+.021*j*sin(angle),
              z+.017, .003, .019, .002, angle+.24)


def mushroom(x, y, z, angle, cooked=True):
    oval("Cream", x, y, z, .015, .032, .013, angle)
    x, y = x-.024*sin(angle), y+.024*cos(angle)
    oval("Gills", x, y, z+.003, .038, .016, .014, angle)
    oval("Cap" if cooked else "Grain", x, y+.005, z+.011, .039, .021, .018, angle)


def nest():
    oval("Wheat", 0, 0, .021, .097, .096, .021)
    for j in range(11):
        points = []
        for k in range(40):
            t = tau*k/40
            r = .103-.0058*j+.007*cos(3*t+1.7*j)+.004*sin(5*t+j)
            points.append((r*cos(t)+.006*sin(j), r*sin(t)+.006*cos(j),
                           .013+.004*j+.005*sin(3*t+2.1*j)))
        strand("Wheat" if j % 3 == 0 else "Pasta", points, .0065, True)


def raw_rice():
    # A warm, uneven heap with separate long grains, unlike the white cooked dome.
    kit.lathe("Ivory", [(0,.06,.057),(.009,.066,.061),(.026,.05,.044),
                        (.038,.028,.022),(.041,.011,.009)], 5, .065, 24)
    for j in range(38):
        a = j * 2.4
        r = .0098 * j**.5
        z = .042 - 8*r*r
        grain = oval(("Rice", "Grain", "Seed", "Ivory")[j % 4], r*cos(a), r*sin(a)*.93,
                     z, .0115, .0048, .0042, a+.52*sin(j))
        grain.rotation_euler.y = r*9
    portion("F_GRAIN_RICE_RAW", .136)


def rice():
    oval("Rice", 0, 0, .019, .104, .104, .041)
    for j in range(32):
        a = 2.4*j
        r = .016*j**.5
        oval("Grain" if j % 5 == 0 else "Sugar", r*cos(a), r*sin(a),
             .018+.041*(1-(r/.104)**2)**.5, .014, .007, .006, a*.6)


def portion(code, width):
    # Fit only the food. The same 30 cm plate is shared by every recipe.
    bake(code+"_content")
    obj = bpy.context.object
    lo = Vector(min(v[i] for v in obj.bound_box) for i in range(3))
    hi = Vector(max(v[i] for v in obj.bound_box) for i in range(3))
    factor = width/max(hi.x-lo.x, hi.y-lo.y)
    center = (lo+hi)*.5
    center.z = lo.z
    for v in obj.data.vertices:
        v.co = (v.co-center)*factor
        if code.startswith("D_"):
            v.co.z += .018
    kit.OUT = next(ROOT.rglob(code+".glb")).parent
    kit.save(code)


def seafood(kind, cooked):
    if kind == "FISH":
        for j in (-1, 0, 1):
            fish(.061*j, .012*(1-j*j), .021+.004*j, -.32*j, cooked)
    else:
        for j in (-1, 0, 1):
            shrimp(.083*j, .023-.054*abs(j), .024, .42+.56*j, cooked, .84)


def rolls(fish_roll):
    for x, y in [(-.057,-.039), (.057,-.039), (0,.051)]:
        for tone, r, z, h in [("Nori",.053,0,.061), ("Rice",.044,.055,.01)]:
            roll = kit.lathe(tone, [(z,r*.93,r*.93),(z+.003,r,r),(z+h,r,r)], count=20)
            roll.location = (x,y,0)
        for j in range(8):
            a = j*tau/8
            oval("Seed" if j % 3 else "Grain", x+.035*cos(a), y+.035*sin(a),
                 .065,.009,.004,.0025,a+1.38)
        if fish_roll:
            block("Salmon", x,y,.066,.022,.021,.006,.26)
            oval("Cream",x+.009,y,.072,.006,.017,.002,.28)
        else:
            # Three cucumber batons show a dark skin edge and a paler centre.
            for dx, dy, tone in [(-.012,.009,"Leaf"),(.01,.01,"Cucumber"),(.003,-.012,"Olive")]:
                block(tone,x+dx,y+dy,.068,.011,.01,.007,-.18)
                block("Vein",x+dx+.002,y+dy,.075,.007,.007,.0015,-.18)


def pasta(kind):
    nest()
    if kind == "SEAFOOD":
        fish(-.044,-.016,.065,.42,True,.86)
        shrimp(.041,.005,.067,-1.35,True,.87)
    else:
        for j in range(4):
            a = j*tau/4+.4
            p = (.055*cos(a), .055*sin(a), .058, a+tau/4)
            if kind == "BEEF":
                meat(*p, True)
            else:
                mushroom(*p)
    for j in range(3):
        a = j*tau/3
        oval("Basil",.016*cos(a),.016*sin(a),.084,.024,.011,.006,a)


def salad(kind):
    for i in range(10):
        a = i*tau/10
        leaf = oval(["Leaf","Lettuce","Basil"][i%3],.065*cos(a),.065*sin(a),
                    .024+.004*(i%3),.056,.037,.021,a)
        leaf.rotation_euler.y = -.32
    for j in range(5):
        a = j*tau/5
        x, y = .051*cos(a), .051*sin(a)
        if "CUCUMBER" in kind and j in (1,3):
            oval("Olive",x,y,.057,.036,.032,.013)
            oval("Vein",x,y,.065,.031,.027,.01)
            oval("Seed",x,y,.071,.024,.021,.005)
            for k in range(3):
                angle = k*tau/3
                oval("Cucumber",x+.011*cos(angle),y+.009*sin(angle),.076,.006,.003,.0015,angle)
        elif "TOMATO" in kind:
            oval("Cherry",x,y,.057,.033,.031,.024)
            oval("Peach",x-.007,y-.007,.079,.011,.005,.003)
        else:
            oval("Lettuce",x,y,.051,.046,.026,.019,a+.8)


def fried(kind):
    combo = kind == "NUGGETS_FRIES"
    if "FRIES" in kind:
        for i in range(10):
            j = i%5-2
            block("Gold" if i%3 else "Pasta", j*.023-(.051 if combo else 0),
                  .011*sin(i*4), .013+.023*(i//5), .011, .076+.013*cos(i), .011,
                  -.19*j+(.32 if i<5 else -.22))
    if "NUGGETS" in kind:
        for j in range(3 if combo else 5):
            a = j*tau/5
            x,y = (.065,.064*(j-1)) if combo else (.072*cos(a),.072*sin(a))
            block("Toast",x,y,.022,.042,.032,.021,a+.42)
            for k in range(3):
                oval("Gold",x+.017*cos(k*2+a),y+.014*sin(k*2+a),.047,.006,.005,.003)
            oval("Crumb",x,y,.036,.039,.029,.013,a+.42)


def burrito(kind):
    for j in (-1,1):
        x = j*.049
        block("Marbling",x,0,.039,.047,.092,.039).rotation_euler.x = .15
        for i in range(3):
            block("Toast",x,.042*(i-1),.078+.006*i-.006,.037,.004,.002,-.29)
        for i, tone in enumerate(["Basil","Beef" if kind=="BEEF" else "Cap","Cherry"]):
            oval(tone,x+.023*(i-1),-.092,.031,.017,.014,.024)


def drumstick():
    # Two rounded bone ends remain visible at the scale of the order card.
    oval("Fat", .064, .011, .041, .056, .016, .015, .22)
    for side in (-1, 1):
        oval("Sugar", .111, .022+side*.012, .042, .017, .017, .019)
    oval("Poultry", -.042, -.009, .049, .082, .068, .051, .16)
    oval("Poultry", .009, .001, .046, .058, .043, .038, .16)
    oval("Skin", -.052, -.004, .083, .062, .049, .022, .18)
    for j in range(3):
        oval("Fat", -.084+.019*j, -.023+.011*j, .103, .006, .004, .002)


def raw_prawn():
    # One swept carapace. Narrow cream rings follow the curve of the shell.
    sections = [
        (176, .002, "Prawn"), (171, .020, "Prawn"), (161, .034, "Prawn"),
        (148, .041, "Prawn"), (130, .042, "Prawn"), (115, .039, "Prawn"),
    ]
    for i, start in enumerate((112, 82, 51, 19, -14)):
        r = .038 - .0046*i
        sections.extend([(start, r*.96, "Marbling"), (start-6, r*.94, "Prawn"),
                         (start-14, r, "Prawn"), (start-23, r*.95, "Prawn")])
    sections.extend([(-46, .014, "Shell"), (-55, .012, "Shell"), (-62, .006, "Shell")])
    count = 20
    verts, faces, colors = [], [], []
    for j, (degrees, radius, tone) in enumerate(sections):
        angle = degrees*tau/360
        for k in range(count):
            phi = tau*k/count
            offset = radius*cos(phi)
            verts.append(((.086+offset)*cos(angle), (.066+offset)*sin(angle),
                          radius*.87*sin(phi)))
            if j:
                a = (j-1)*count+k
                b = (j-1)*count+(k+1)%count
                faces.append((a,b,b+count,a+count))
                shell = sections[j-1][2]
                colors.append("Blush" if shell == "Prawn" and 7 <= k <= 12 else shell)
    faces.extend([list(reversed(range(count))), list(range(len(verts)-count,len(verts)))])
    colors.extend(["Prawn", "Shell"])
    mesh = bpy.data.meshes.new("PrawnShell")
    mesh.from_pydata(verts, [], faces)
    mesh.update()
    tones = ["Prawn", "Blush", "Marbling", "Shell"]
    for tone in tones:
        mesh.materials.append(kit.material(tone))
    for face, tone in zip(mesh.polygons, colors):
        face.material_index = tones.index(tone)
        face.use_smooth = True
    bpy.context.collection.objects.link(bpy.data.objects.new("PrawnShell", mesh))

    # A small painted eye and glint on the broad end, no protruding stalks.
    oval("Cocoa", -.091, .028, .029, .0065, .0065, .0028)
    oval("Sugar", -.093, .03, .0315, .0022, .0022, .001)
    oval("Marbling", -.060, .059, .035, .012, .003, .002, .51)
    # The two flattened lobes meet at the last shell segment.
    for side in (-1, 1):
        angle = .48 + side*.5
        oval("Shell", .046-.028*cos(angle), -.055-.028*sin(angle), 0,
             .038, .018, .011, angle)
        oval("Prawn", .046-.035*cos(angle), -.055-.035*sin(angle), .008,
             .023, .007, .004, angle)
    portion("F_SWEEP_SHRIMP_RAW", .192)


def steak():
    oval("Fat", 0, 0, .024, .115, .077, .027, .23)
    oval("Beef", -.003, 0, .037, .106, .069, .024, .23)
    oval("Fat", -.051, -.013, .056, .022, .021, .007)
    oval("Blush", -.051, -.013, .062, .012, .012, .003)
    for i in range(3):
        x = -.015+i*.027
        strand("Blush", [(x,-.05,.049),(x+.01,-.018,.06),
                         (x-.004,.012,.06),(x+.015,.054,.051)],.0036)


def butcher_and_fryer():
    for code, make in [("CHICKEN",drumstick), ("BEEF",steak)]:
        make()
        portion("F_CHUNK_"+code+"_RAW", .207)
    for j in range(5):
        a = tau*j/5
        x, y = .065*cos(a), .065*sin(a)
        block("Poultry", x,y,.024,.039,.029,.022,a+.35)
        oval("Skin",x,y,.045,.027,.017,.006,a+.35)
    portion("F_CHUNK_CHICKEN_CUT", .185)
    fried("NUGGETS")
    portion("F_CHUNK_CHICKEN_COOK", .184)
    fried("FRIES")
    portion("F_BULB_POTATO_COOK", .181)


def build():
    raw_rice()
    raw_prawn()
    butcher_and_fryer()
    for kind in ("FISH","SHRIMP"):
        for state in ("CUT","COOK"):
            seafood(kind, state=="COOK")
            portion(f"F_SWEEP_{kind}_{state}", .19)
    for state in ("CUT","COOK"):
        for j in range(4):
            meat(.044*(-1)**j, .033*(1 if j<2 else -1), .022+.002*j, .23*(-1)**j, state=="COOK")
        portion("F_CHUNK_BEEF_"+state, .167)
    for state in ("CUT", "COOK"):
        for j in range(4):
            a = j*tau/4+.4
            mushroom(.042*cos(a),.042*sin(a),.018,a-tau/4, state=="COOK")
        portion("F_COMPOUND_MUSHROOM_"+state, .178)
    # The two cucumber stages are supplied GLBs, not generated portions.
    kit.lathe("Sauce", [(0,.08,.08),(.018,.1,.1),(.034,.079,.079),(.041,.04,.04)], 7,.08,42)
    for j in range(8):
        a = tau*j/8
        oval("Cherry",.062*cos(a),.062*sin(a),.034,.022,.017,.011,a)
    portion("F_BULB_TOMATO_COOK", .182)
    nest()
    portion("F_DOUGH_PASTA_COOK", .18)
    rice()
    portion("F_GRAIN_RICE_COOK", .15)
    for kind in ("FISH","SHRIMP"):
        plate()
        seafood(kind, False)
        portion(f"D_SUSHI_{kind}_SASHIMI", .239)
    for kind in ("FISH","CUCUMBER"):
        plate()
        rolls(kind=="FISH")
        portion(f"D_SUSHI_{kind}_SUSHI", .228)
    for family, make, kinds in [
        ("PASTA", pasta, ["BEEF_PASTA","SEAFOOD_PASTA","MUSHROOM_PASTA"]),
        ("SALAD", salad, ["LETTUCE_SALAD","LETTUCE_TOMATO_SALAD","LETTUCE_TOMATO_CUCUMBER_SALAD"]),
        ("FRIED", fried, ["NUGGETS","FRIES","NUGGETS_FRIES"]),
        ("BURRITO", burrito, ["BEEF_BURRITO","MUSHROOM_BURRITO"]),
    ]:
        for kind in kinds:
            plate()
            make(kind if family in ("SALAD","FRIED") else kind.split("_")[0])
            portion(f"D_{family}_{kind}", .218 if family == "BURRITO" else .232)


if __name__ == "__main__":
    bpy.ops.wm.read_factory_settings(use_empty=True)
    if "--raw-prawn" in sys.argv:
        raw_prawn()
    elif "--sushi-prep" in sys.argv:
        raw_rice()
        for kind in ("FISH", "CUCUMBER"):
            plate()
            rolls(kind == "FISH")
            portion(f"D_SUSHI_{kind}_SUSHI", .228)
        plate()
        salad("LETTUCE_TOMATO_CUCUMBER_SALAD")
        portion("D_SALAD_LETTUCE_TOMATO_CUCUMBER_SALAD", .232)
    else:
        build()
