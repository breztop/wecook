"""Rebuild the four stylized sausage GLBs (Blender background mode).
   blender -b -t 2 -P scripts/build_sausage.py
   All geometry is in food-local coordinates; Y-up conversion is done by glTF.
"""
from pathlib import Path
import sys
from math import sin, cos, pi, sqrt
import random
import bpy

sys.path.insert(0, str(Path(__file__).resolve().parent))
from authoring_paths import stage_root, destination
from mathutils import Vector

OUT = stage_root() / "ingredients/sweep"
def mat(name, color, roughness):
    m = bpy.data.materials.new(name)
    def lin(c):
        return c/12.92 if c < .04045 else ((c+.055)/1.055)**2.4
    rgba = [lin(c/255) for c in bytes.fromhex(color)] + [1]
    m.diffuse_color = rgba
    m.use_nodes = True
    bsdf = m.node_tree.nodes["Principled BSDF"]
    bsdf.inputs["Base Color"].default_value = rgba
    bsdf.inputs["Roughness"].default_value = roughness
    return m

raw = mat("Rose paprika casing", "c94037", .38)
seam = mat("Dark red casing folds", "852f30", .54)
raw_gloss = mat("Casing warm highlights", "e96550", .45)
cut = mat("Rose meat cross section", "ed9080", .66)
fat = mat("Cream marbling", "f9d2ab", .75)
dark_cut = mat("Meat flecks", "bb5547", .73)
cooked = mat("Roasted copper casing", "a44927", .46)
cooked_dark = mat("Roasted seam", "6a2e25", .53)
char = mat("Charred casing", "33282b", .82)
char_dark = mat("Charred folds", "201b20", .9)

def mesh(name, verts, faces, materials, indices=None, smooth=True):
    data = bpy.data.meshes.new(name)
    data.from_pydata(verts, [], faces)
    data.update()
    o = bpy.data.objects.new(name, data)
    bpy.context.collection.objects.link(o)
    for material in materials: data.materials.append(material)
    for i,p in enumerate(data.polygons):
        p.use_smooth = smooth
        if indices is not None: p.material_index = indices[i]
    return o

def oval(name, loc, scale, mat, segments=12, rings=6):
    bpy.ops.mesh.primitive_uv_sphere_add(segments=segments, ring_count=rings, location=loc)
    o = bpy.context.object
    o.name = name
    o.scale = scale
    o.data.materials.append(mat)
    for p in o.data.polygons: p.use_smooth=True
    return o

def curved_link(casing, folds, state):
    # Tied ends, rounded shoulders, wide body, and a pronounced banana-like
    # bend distinguish this from the straight cucumber even at small screen size.
    radius=.037
    n=40
    profile=[(-.116,.005),(-.111,.012),(-.104,.019),(-.099,.013),
             (-.094,.024),(-.087,.033),(-.074,.037),(-.054,.038),
             (-.027,.039),(0,.039),(.027,.039),(.054,.038),
             (.074,.037),(.087,.033),(.094,.024),(.099,.013),
             (.104,.019),(.111,.012),(.116,.005)]
    vs=[]; fs=[]; mi=[]
    for i,(x,r) in enumerate(profile):
        y=.038*(x/.116)**2-.018
        dydx=2*.038*x/.116**2
        nor=Vector((-dydx,1,0)).normalized()
        for j in range(n):
            a=2*pi*j/n
            crimp=1+.11*cos(6*a) if i in (0,1,2,3,15,16,17,18) else 1+.012*cos(3*a+x*40)
            vs.append((x+nor.x*r*cos(a)*crimp,y+nor.y*r*cos(a)*crimp,.040+r*sin(a)*crimp))
        if i:
            for j in range(n):
                fs.append(((i-1)*n+j,(i-1)*n+(j+1)%n,i*n+(j+1)%n,i*n+j))
                mi.append(1 if i in (3,16) else 0)
    fs += [tuple(reversed(range(n))),tuple(range((len(profile)-1)*n,len(profile)*n))]
    mi += [1,1]
    link=mesh("Curved sausage with tied ends",vs,fs,[casing,folds],mi)
    # Short, subtly contrasting pleats where the casing twists at either end.
    for sign in (-1,1):
        for a in (0.6, 1.4, 2.2):
            x=sign*.104
            y=.038*(x/.116)**2-.018
            oval("Twisted casing fold",(x,y+.017*cos(a),.040+.017*sin(a)),(.008,.004,.003),folds)
    if state == "COOK":
        for x in (-.054,0,.054):
            mark=oval("Grilled score", (x,.038*(x/.116)**2-.018,.077),(.004,.023,.003),folds)
            mark.rotation_euler.z=.38
    if state == "BURN":
        for x,y in [(-.053,.004),(.017,-.007),(.067,.015)]:
            oval("Char blister",(x,y,.077),(.013,.011,.004),folds)

def slice_coin(x,y,z,r,turn,seed):
    # Broad meat face bordered by a visible dark skin ring, with separate
    # fat flecks. Beveled 3D side wall gives the slices depth rather than dots.
    n=40
    rings=[(z,.88*r),(z+.004,r),(z+.026,r),(z+.032,.94*r),
           (z+.033,.82*r),(z+.033,.02*r)]
    vs=[]; fs=[]; mi=[]
    for j,(h,rr) in enumerate(rings):
        for i in range(n):
            a=2*pi*i/n
            radius=rr*(1+.014*cos(a*5+turn))
            vs.append((x+radius*cos(a),y+radius*sin(a),h))
        if j:
            for i in range(n):
                fs.append(((j-1)*n+i,(j-1)*n+(i+1)%n,j*n+(i+1)%n,j*n+i))
                mi.append(0 if j<=3 else (1 if j==4 else 2))
    fs.extend([tuple(reversed(range(n))),tuple(range((len(rings)-1)*n,len(rings)*n))]);mi.extend([0,2])
    mesh("Thick sausage cross-section",vs,fs,[raw,seam,cut],mi)
    rng=random.Random(seed)
    points=[(-.32,-.20),(.30,.21),(.15,-.37),(-.32,.32),(.01,.04)]
    for i,(dx,dy) in enumerate(points):
        a=turn
        px=r*(dx*cos(a)-dy*sin(a))
        py=r*(dx*sin(a)+dy*cos(a))
        fleck=oval("Fat marbling" if i!=3 else "Paprika fleck",
                   (x+px,y+py,z+.0335),(r*rng.uniform(.10,.17),r*rng.uniform(.065,.13),.0018),
                   fat if i!=3 else dark_cut,10,5)
        fleck.rotation_euler.z=rng.uniform(-pi,pi)

def reset():
    bpy.ops.object.select_all(action="SELECT")
    bpy.ops.object.delete(use_global=False)

def export(state):
    # Bake one rigid mesh per asset, retaining origin on the counter surface.
    bpy.ops.object.select_all(action="SELECT")
    bpy.context.view_layer.objects.active=bpy.context.selected_objects[0]
    bpy.ops.object.join()
    ob=bpy.context.object
    bpy.ops.object.transform_apply(location=False, rotation=True, scale=True)
    bpy.context.scene.cursor.location=(0,0,0)
    bpy.ops.object.origin_set(type="ORIGIN_CURSOR")
    ob.name="F_SWEEP_SAUSAGE_"+state
    bpy.ops.export_scene.gltf(filepath=str(destination(OUT/(ob.name+".glb"))),export_format="GLB",
                              export_yup=True,export_animations=False,export_cameras=False)
    reset()

reset()
curved_link(raw,seam,"RAW")
export("RAW")
# Four chunky coins occupy a compact 2-by-2 area. Their slight elevation and
# offset avoids hiding the meat faces behind a pile when viewed from above.
for i,(x,y,z,r) in enumerate([(-.052,-.045,0,.048),(.052,-.042,.003,.047),
                               (-.043,.05,.003,.047),(.052,.054,0,.048)]):
    slice_coin(x,y,z,r,i*1.3,840+i)
export("CUT")
curved_link(cooked,cooked_dark,"COOK")
export("COOK")
curved_link(char,char_dark,"BURN")
export("BURN")
