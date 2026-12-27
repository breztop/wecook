"""Build two candidate steamed-dough meshes in the guarded staging directory."""
import bpy, math, sys
from pathlib import Path
sys.path.insert(0, str(Path(__file__).resolve().parent))
from authoring_paths import stage_root, destination
out=stage_root() / "dishes/bao"

def material(name,color):
 m=bpy.data.materials.new(name);m.diffuse_color=(*color,1);m.use_nodes=True
 bs=m.node_tree.nodes.get("Principled BSDF");bs.inputs["Base Color"].default_value=(*color,1)
 bs.inputs["Roughness"].default_value=.69
 return m

def mesh(name,verts,faces,mat):
 me=bpy.data.meshes.new(name);me.from_pydata(verts,[],faces);me.update()
 o=bpy.data.objects.new(name,me);bpy.context.collection.objects.link(o);me.materials.append(mat)
 for poly in me.polygons:poly.use_smooth=True
 return o

def export(path,objects):
 bpy.ops.object.select_all(action="DESELECT")
 for obj in objects:obj.select_set(True)
 bpy.context.view_layer.objects.active=objects[0]
 bpy.ops.export_scene.gltf(filepath=str(destination(out/path)),export_format='GLB',use_selection=True,export_apply=True)
 for obj in objects:bpy.data.objects.remove(obj,do_unlink=True)

dough=material('Steamed snow dough',(.62,.55,.43))
pleat=material('Dough crease',(.46,.38,.28))
# 12 tapered pleats spiral toward pinched tip, rounded sides & flat bottom.
verts=[];faces=[];n=120;rings=38
for j in range(rings+1):
 u=j/rings
 z=.153*u
 radius=.103*(math.sin(math.pi*(u*.93+.035))**.67)
 if j==0: radius=.047
 if j==rings: radius=.012
 for i in range(n):
  a=i*2*math.pi/n
  w=(math.sin(math.pi*u)**.8)*(0.12+0.88*u)
  ridge=(.5+.5*math.cos(12*a+2.7*u))**2
  r=radius*(1+.13*ridge*w)
  height=z+.012*ridge*w
  verts.append((r*math.cos(a),r*math.sin(a),height))
for j in range(rings):
 for i in range(n):
  k=j*n+i;l=j*n+(i+1)%n
  faces.append((k,l,l+n,k+n))
faces.extend([tuple(range(n-1,-1,-1)),tuple(rings*n+i for i in range(n))])
b=mesh('BaoPleatedDough',verts,faces,dough)
b.data.materials.append(pleat)
# Darker inner valleys are subtle actual material creases above mid-height.
for face in b.data.polygons:
 if face.index < rings*n:
  ring=face.index//n; i=face.index%n; u=ring/rings
  if u>.47 and math.cos(12*i*2*math.pi/n+2.7*u)<-.80:
   face.material_index=1
export('bao_pleated_unit.glb',[b])
# Flower roll: three thick folded spiral petals, rounded dough ribbons with
# real continuous geometry (not lines painted onto a sphere).
objects=[]
for side in (-1,1):
 verts=[];faces=[];steps=104;cross=18
 for j in range(steps+1):
  u=j/steps; a=math.pi*(.02+2.35*u)
  rad=.014+.047*u
  center=(side*.040+side*rad*math.cos(a),.80*rad*math.sin(a),.065+.025*math.sin(a))
  tangent=(-side*math.sin(a),.80*math.cos(a),.18*math.cos(a))
  norm=(side*math.cos(a),math.sin(a),0)
  tube=.026+.007*math.sin(math.pi*u)
  for i in range(cross):
   angle=2*math.pi*i/cross
   verts.append((center[0]+norm[0]*tube*math.cos(angle),center[1]+norm[1]*tube*math.cos(angle),center[2]+tube*.90*math.sin(angle)))
 for j in range(steps):
  for i in range(cross):
   a=j*cross+i;b=j*cross+(i+1)%cross
   faces.append((a,b,b+cross,a+cross))
 faces.extend([tuple(range(cross-1,-1,-1)),tuple(steps*cross+i for i in range(cross))])
 objects.append(mesh('FlowerDoughCurl'+str(side),verts,faces,dough))
export('flower_roll_unit.glb',objects)
