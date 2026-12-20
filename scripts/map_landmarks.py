"""Original table-top scenery. Coordinates use Blender Z up, storefronts face -Y."""
from math import cos, sin, tau, pi, sqrt

import bpy
from mathutils import Vector, Matrix
from mathutils.bvhtree import BVHTree

INK, WOOD, OAK = "39283b", "783d35", "b56038"
GOLD, CREAM, WHITE = "ffb633", "ffe4a4", "fff8dc"
ROSE, RED, LAKE, NIGHT = "ff7057", "c13145", "20acac", "214369"
LEAF, LIME, PINE = "59ad46", "bddb39", "1f7961"
STONE, SHADE = "ead5ac", "b79783"
points, polygons, tones = [], [], []


def linear(tone):
    return Vector([((v / 255 + .055) / 1.055) ** 2.4 for v in bytes.fromhex(tone)])


def solid(tone, pos, rings, rotation=None):
    """Connect CCW profiles. Keep hard facets so roof ridges catch sunlight."""
    start, n = len(points), len(rings[0])
    at = Vector(pos)
    for ring in rings:
        for v in ring:
            points.append(at + (rotation @ Vector(v) if rotation else Vector(v)))
    faces = [tuple(reversed(range(start, start + n)))]
    for row in range(len(rings)-1):
        for i in range(n):
            a = start + row*n + i
            b = start + row*n + (i+1) % n
            faces.append((a, b, b+n, a+n))
    faces.append(tuple(range(len(points)-n, len(points))))
    polygons.extend(faces)
    tones.extend([linear(tone)] * len(faces))


def box(tone, pos, size, r=0, tilt=0, yaw=0):
    x, y, z = [a/2 for a in size]
    r = min(r, .87*x, .87*y, .87*z)
    def profile(w, d, h):
        return [(-w, -d, h), (w, -d, h), (w, d, h), (-w, d, h)]
    rings = [profile(x, y, -z), profile(x, y, z)] if not r else [
        profile(x-r, y-r, -z), profile(x, y, -z+r), profile(x, y, z-r), profile(x-r, y-r, z)]
    solid(tone, pos, rings, Matrix.Rotation(yaw, 3, 'Z') @ Matrix.Rotation(tilt, 3, 'X'))


def lathe(tone, pos, profile, n=12, front=False, stretch=1):
    rings = [[(r*cos(tau*i/n), r*stretch*sin(tau*i/n), h) for i in range(n)] for h, r in profile]
    solid(tone, pos, rings, Matrix.Rotation(pi/2, 3, 'X') if front else None)


def rod(tone, pos, radius, length, n=10, front=False):
    lathe(tone, pos, [(-length/2, radius), (length/2, radius)], n, front)


def ball(tone, pos, r, height=1, n=9):
    lathe(tone, pos, [(r*height*sin(a), r*cos(a)) for a in (-1.39,-.83,-.26,.32,.89,1.39)], n)


def export_part(name):
    # Store diffuse colour and short-range occlusion together. One material
    # per landmark avoids a draw call per brick, window or roof colour.
    mesh = bpy.data.meshes.new(name)
    mesh.from_pydata(points, [], polygons)
    mesh.update()
    obj = bpy.data.objects.new(name, mesh)
    bpy.context.collection.objects.link(obj)
    attr = mesh.color_attributes.new(name="Tint", type="BYTE_COLOR", domain="CORNER")
    tree = BVHTree.FromPolygons(points, polygons)
    # Sample a cosine-weighted hemisphere at each face centre, offset just
    # outside the surface to avoid self-intersection.
    samples = [(sqrt((i+.5)/14)*cos(2.4*i), sqrt((i+.5)/14)*sin(2.4*i), sqrt(1-(i+.5)/14))
               for i in range(14)]
    for poly, color in zip(mesh.polygons, tones):
        normal = poly.normal
        tangent = normal.orthogonal().normalized()
        up = normal.cross(tangent)
        origin = poly.center + normal*.008
        occlusion = 0
        for x,y,z in samples:
            hit = tree.ray_cast(origin, x*tangent+y*up+z*normal, .56)[3]
            if hit is not None:
                occlusion += (1-hit/.56)/14
        warm = max(0, normal.z)
        for index in poly.loop_indices:
            height = points[mesh.loops[index].vertex_index].z
            light = (1-.68*occlusion) * (.75+.25*min(1,max(0,height*3)))
            attr.data[index].color = (*[c*light*f for c,f in zip(color,(.94+.06*warm,.95+.05*warm,1))],1)
    mat = bpy.data.materials.get("DistrictTint")
    if not mat:
        mat = bpy.data.materials.new("DistrictTint")
        mat.use_nodes = True
        tint = mat.node_tree.nodes.new("ShaderNodeVertexColor")
        tint.layer_name = "Tint"
        shader = mat.node_tree.nodes["Principled BSDF"]
        shader.inputs["Roughness"].default_value = .78
        mat.node_tree.links.new(tint.outputs["Color"], shader.inputs["Base Color"])
    mesh.materials.append(mat)
    points.clear()
    polygons.clear()
    tones.clear()


def spire(x, y, r, h):
    p = (x,y,0)
    lathe(STONE,p,[(0,r*1.15),(.32,r*1.15),(.55,r),(h-.3,r),(h,r*1.19)],12)
    for z, k, c in [(.31,1.19,SHADE),(h-.4,1.04,SHADE),(h-.13,1.22,CREAM),(h,1.23,WOOD)]:
        rod(c,(x,y,z),r*k,.11,12)
    for i in range(8):
        a = tau*i/8
        box(NIGHT,(x+r*sin(a),y-r*cos(a),h-.89),(.23,.07,.56),.025,yaw=a)
        box(GOLD,(x+(r+.04)*sin(a),y-(r+.04)*cos(a),h-.87),(.09,.04,.32),yaw=a)
    for j in range(4):
        width = (1.47-j*.31)*r
        z = h+j*r*.52
        lathe(["164873","10658d","1982a0","29aeb2"][j],(x,y,z),
              [(0,width*.9),(.095,width),(.23,width*.78),(.64*r,max(.07,width-.46*r))],12)
    rod(GOLD,(x,y,h+2.26*r),.048,.78,8)
    ball(GOLD,(x,y,h+2.26*r+.37),.104)
    box(RED,(x+.32,y,h+2.26*r+.15),(.61,.054,.29),.022)
    box(ROSE,(x+.69,y,h+2.26*r+.11),(.2,.054,.26),.019)


def clockhouse():
    box(SHADE,(0,.2,.21),(5,2.3,.44),.12)
    box(STONE,(0,.2,1.54),(4.7,2.1,2.72),.09)
    for j in range(9):
        box(CREAM,(-2+j*.5,-.8,3.03),(.32,.32,.43),.045)
    for x,h in [(-2.04,3.25),(2.04,2.87)]:
        spire(x,-.36,.67,h)
    spire(-.36,.57,1.07,4.42)
    box(CREAM,(0,-.97,1.81),(2.16,.67,3.59),.07)
    for z in [.24,2.12,3.5]:
        box(SHADE,(0,-.98,z),(2.28,.75,.16),.05)
    for j in range(3):
        box([NIGHT,"166794",LAKE][j],(0,-.96,3.69+j*.24),(2.6-.48*j,1.28-.17*j,.29),.105)
    for r,c,y in [(.65,WOOD,-1.33),(.57,GOLD,-1.405),(.46,WHITE,-1.47)]:
        rod(c,(0,y,2.84),r,.105,24,True)
    for i in range(12):
        a = tau*i/12
        rod(WOOD,(.37*sin(a),-1.54,2.84+.37*cos(a)),.034,.021,6,True)
    box(INK,(0,-1.56,3.0),(.065,.055,.37))
    box(INK,(.1,-1.57,2.84),(.25,.045,.065))
    rod(RED,(0,-1.6,2.84),.065,.04,10,True)
    for r,c,y in [(.83,SHADE,-1.34),(.7,WOOD,-1.42),(.58,"592a32",-1.48)]:
        box(c,(0,y,.57),(2*r,.12,1.14))
        rod(c,(0,y,1.13),r,.12,20,True)
    for j in range(-3,4):
        x = j*.154
        h = 1.08+sqrt(.55**2-x*x)
        box(OAK,(x,-1.56,h/2),(.129,.06,h),.014)
    for z in [.39,1.08]:
        box(INK,(0,-1.61,z),(1.14,.055,.105))
        for x in [-.46,.46]:
            rod(GOLD,(x,-1.65,z),.04,.04,8,True)
    for side in [-1,1]:
        box(RED,(side*1.2,-1.1,1.73),(.35,.07,1.25))
        box(GOLD,(side*1.2,-1.16,1.86),(.17,.05,.31))
    export_part("Clockhouse")


def shop(name, roof, cloth, body):
    box(WOOD,(0,0,.18),(3.28,2.35,.33),.075)
    box(body,(0,0,1.38),(3.08,2.1,2.4),.065)
    for x in [-1.47,-.51,.51,1.47]:
        box(WOOD,(x,-1.05,1.36),(.12,.14,2.4),.025)
    for z in [.43,1.54,2.52]:
        box(WOOD,(0,-1.06,z),(3.22,.19,.12),.026)
    for x in [-1,0,1]:
        for z in [.98,2.08]:
            box(NIGHT,(x,-1.074,z),(.81,.065,.76),.019)
            for dx in [-.18,.18]:
                box("ffce65",(x+dx,-1.119,z),(.286,.048,.58),.016)
            box(OAK,(x,-1.15,z),(.82,.04,.06))
    for i in range(5):
        w = 3.77-.11*i
        box(roof,(0,0,2.63+.164*i),(w,2.88-.51*i,.223),.077)
        box(NIGHT,(0,-1.43+.255*i,2.6+.164*i),(w-.06,.092,.073),.025)
        for j in range(-5,6):
            box(CREAM if not i and abs(j)==5 else roof,(.312*j,-1.34+.255*i,2.72+.164*i),(.082,.39,.088),.035,.45)
    box(GOLD,(0,0,3.42),(3.54,.26,.14),.062)
    for i in range(11):
        x = (i-5)*.292
        c = cloth if i%2==0 else WHITE
        box(c,(x,-1.33,1.69),(.298,.77,.069),.022,.32)
        box(c,(x,-1.68,1.44),(.292,.07,.245),.03)
        rod(c,(x,-1.68,1.328),.146,.066,10,True)
    box(OAK,(0,-1.33,.42),(2.58,.51,.61),.032)
    box(GOLD,(0,-1.33,.75),(2.71,.55,.105),.045)
    for i in range(-4,5):
        ball([RED,LIME,GOLD][i//3+1],(i*.256,-1.42,.91),.129,n=7)
    for x in [-1.53,1.53]:
        ball(RED,(x,-1.47,1.04),.203,1.28)
        for z in [.81,1.27]:
            rod(GOLD,(x,-1.47,z),.14,.078)
    # A large dimensional sign, readable even from the overview.
    if name=="Bakery":
        for i in range(13):
            a = tau*i/13
            x,z = .58*cos(a),3.84+.58*sin(a)
            ball("d88740",(x,-.15,z),.321)
            ball("ff8d99",(x,-.33,z+.045),.248)
            box([CREAM,GOLD,LAKE][i%3],(x,-.56,z+.05),(.123,.055,.062),.024,0,a)
    else:
        lathe(RED,(0,0,3.4),[(0,.5),(.16,.69),(.63,1.04),(.68,1.04)],20)
        rod(WHITE,(0,0,4.09),1.07,.13,20)
        rod(GOLD,(0,0,4.17),.97,.03,20)
        for i in range(3):
            ball(CREAM,(i*.45-.44,0,4.19),.27,.55)
        for x in [.27,.53]:
            box(WOOD,(x,.2,4.63),(.08,.08,1.47),.02,-.46)
    export_part(name)


def beacon():
    for i in range(6):
        r = 1.04-i*.077
        lathe(WHITE if i%2 else RED,(0,0,i*.585),[(0,r),(.585,r-.077)],16)
        if i in [1,3,5]:
            rod(NIGHT,(0,-r+.023,i*.585+.27),.19,.13,16,True)
            rod(GOLD,(0,-r-.052,i*.585+.27),.117,.035,16,True)
    for z,r,c in [(0,.99,NIGHT),(3.5,1,NIGHT),(3.65,1.04,CREAM),(4.13,.99,NIGHT),(4.68,.78,NIGHT)]:
        rod(c,(0,0,z),r,.095,16)
    rod(GOLD,(0,0,4.15),.53,1,16)
    for j in range(12):
        a = j*tau/12
        rod(NIGHT,(.94*cos(a),.94*sin(a),3.9),.032,.47,6)
        if not j%2:
            rod(NIGHT,(.56*cos(a),.56*sin(a),4.15),.053,1,6)
    lathe(RED,(0,0,4.72),[(0,.79),(.19,.72),(.52,.13)],16)
    ball(GOLD,(0,0,5.3),.13)
    export_part("Beacon")


def tree(name,palette):
    lathe(WOOD,(0,0,0),[(0,.24),(.25,.14),(1.5,.094)],8)
    for j in range(9):
        a = 2.4*j
        x,y,z = .62*cos(a),.62*sin(a),1.27+.116*j
        ball(palette[j%3],(x,y,z),.65,1.03,8)
        for k in range(3):
            b = a+k-1
            ball(palette[(j+k)%3],(x+.46*cos(b),y+.46*sin(b),z+.25),.296,.89,7)
        if name=="Orchard":
            ball("ffac21",(x+.64*cos(a),y+.64*sin(a),z),.113,n=7)
    ball(palette[2],(0,0,2.43),.81,.92)
    export_part(name)


def bunting():
    for side in [-1,1]:
        rod(WOOD,(side*2,0,1.19),.058,2.38)
        ball(GOLD,(side*2,0,2.39),.1)
    for i in range(13):
        x=(i-6)*4/13
        z=1.86+.125*x*x
        box(WOOD,(x,0,z),(.36,.031,.036),0)
        lathe([LAKE,RED,GOLD,CREAM][i%4],(x,0,z),[(-.34,.015),(0,.17)],5,stretch=.23)
    export_part("Bunting")


clockhouse()
shop("Bakery","934363","e74f5a","ffc970")
shop("NoodleBar",LAKE,"265486","fff0bd")
beacon()
tree("Orchard",["428a42","73b936","a9cf38"])
tree("PetalTree",["e84c75","ff83a0","ffc2c0"])
bunting()


def street_furniture():
    # A flush turning circle with a brass drain cover and dashed lane paint.
    lathe("41465a", (0,0,0), [(0,1.61),(.039,1.61),(.047,1.55)], 48)
    rod("626779",(0,0,.047),1.46,.006,48)
    for j in range(18):
        a = tau*j/18
        box("ffe7ac",(1.09*cos(a),1.09*sin(a),.053),(.071,.219,.006),yaw=a)
    for c,r,z in [("394351",.44,.055),("ba8b52",.352,.061),("675257",.25,.067)]:
        rod(c,(0,0,z),r,.009,20)
    for j in range(-1,2):
        box("392c37",(.123*j,0,.073),(.045,.29,.012))
    export_part("Junction")

    # Keep the chevron separate so it can sink with the coloured switch.
    for side in [-1,1]:
        for x in [-.26,.23]:
            box(WHITE,(x,side*.25,.118),(.21,.72,.024),.01,yaw=side*.67)
    export_part("Chevron")
    for z,r,c in [(.05,1.39,INK),(.094,1.32,WOOD),(.13,1.24,GOLD),(.145,1.16,INK)]:
        rod(c,(0,0,z),r,.048,32)
    for j in range(12):
        a = tau*j/12
        rod(CREAM,(1.19*cos(a),1.19*sin(a),.165),.048,.024,8)
    export_part("SwitchRim")

    # Two brass collars and a glass cap on each bridge piling.
    lathe(WOOD,(0,0,0),[(-1.1,.17),(.42,.17),(.49,.2),(.57,.17)],10)
    for z in [.12,.47,.6]:
        rod(GOLD,(0,0,z),.199,.061,10)
    rod(NIGHT,(0,0,.65),.16,.1)
    ball(WHITE,(0,0,.76),.144)
    export_part("Piling")

    box(SHADE,(0,0,.13),(1.94,.67,.26),.065)
    box(CREAM,(0,0,.265),(2.04,.74,.112),.035)
    box(WOOD,(0,0,.322),(1.86,.58,.031))
    for i in range(7):
        x = (i-3)*.235
        ball([LEAF,LIME,PINE][i%3],(x,.047*cos(i),.42),.287,.91,7)
        for j in range(2):
            y = -.18+.31*j
            ball([RED,GOLD,WHITE][(j+i)%3],(x+.05*sin(i+j),y,.68),.115,.87,6)
    export_part("Planter")


street_furniture()


def catering_rack():
    # The metal rack on LS_VAN ends at 1.235 m. Leave room to see the flag
    # above the cab, with a small chef's toque over the rear serving hatch.
    box(NIGHT,(-.44,0,1.24),(1.4,.81,.056),.023)
    box(GOLD,(-.44,0,1.28),(1.34,.775,.044),.018)
    box(RED,(-.44,0,1.313),(1.27,.72,.045),.017)
    lathe(WHITE,(-.46,0,1.33),[(0,.29),(.12,.305),(.24,.35)],16)
    rod(ROSE,(-.46,0,1.40),.31,.064,16)
    for x,y,r in [(-.7,0,.194),(-.46,.13,.209),(-.46,-.13,.209),(-.22,0,.196)]:
        ball(WHITE,(x,y,1.59),r,.89,12)
    ball(WHITE,(-.46,0,1.69),.238,.86,12)
    for side in [-1,1]:
        for j in range(9):
            x = -.45 + .142*(j-4)
            tone = RED if j%2==0 else WHITE
            box(tone,(x,side*.58,1.15),(.143,.296,.048),.018,-side*.31)
            rod(tone,(x,side*.71,1.087),.071,.061,10,True)
        box(NIGHT,(.58,side*.64,.92),(.048,.238,.05))
        box(NIGHT,(.58,side*.74,1.0),(.099,.09,.176),.032)
        box(LAKE,(.53,side*.74,1.0),(.025,.077,.149),.011)
        for j in range(7):
            box(GOLD if j%2==0 else RED,(-.43+j*.136,side*.625,.585),(.135,.024,.094))
    export_part("CateringRack")


catering_rack()
