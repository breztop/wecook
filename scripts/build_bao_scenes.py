"""Generate lightweight reusable WeCook bakery scene components."""
from pathlib import Path
P=Path(__file__).resolve().parents[1]/'wecook/assets/dishes/bao'
E=Path(__file__).resolve().parents[1]/'wecook/assets/equipment/bao'
P.mkdir(exist_ok=True);E.mkdir(exist_ok=True)
def num(x):return f'{x:.5g}'
def vec(p):return 'Vector3('+','.join(num(v) for v in p)+')'
def color(c):return 'Color('+','.join(num(v) for v in (*c,1))+')'
class Scene:
 def __init__(self,name):self.ext=[];self.sub=[];self.nodes=[f'[node name="{name}" type="Node3D"]'];self.i=0
 def add(self,path,name,pos=(0,0,0),scale=(1,1,1),rot=(0,0,0),parent='.'):
  self.i+=1;i='e'+str(self.i)
  self.ext.append(f'[ext_resource type="PackedScene" path="res://{path}" id="{i}"]')
  self.nodes.append(f'[node name="{name}" parent="{parent}" instance=ExtResource("{i}")]\nposition = {vec(pos)}\nscale = {vec(scale)}\nrotation = {vec(rot)}')
 def shape(self,name,typ,pos,scale,c,extra='',parent='.',rot=(0,0,0)):
  self.i+=1;i=str(self.i)
  self.sub.append(f'[sub_resource type="{typ}" id="m{i}"]\n'+extra)
  self.sub.append(f'[sub_resource type="StandardMaterial3D" id="c{i}"]\nalbedo_color = {color(c)}\nroughness = 0.78')
  self.nodes.append(f'[node name="{name}" type="MeshInstance3D" parent="{parent}"]\nposition = {vec(pos)}\nscale = {vec(scale)}\nrotation = {vec(rot)}\nmesh = SubResource("m{i}")\nmaterial_override = SubResource("c{i}")')
 def box(self,name,pos,size,c,parent='.',rot=(0,0,0)): self.shape(name,'BoxMesh',pos,size,c,parent=parent,rot=rot)
 def ball(self,name,pos,size,c,parent='.'):self.shape(name,'SphereMesh',pos,size,c,'radius = 0.5\nheight = 1.0\nradial_segments = 24\nrings = 12',parent)
 def cyl(self,name,pos,size,c,parent='.',rot=(0,0,0)):self.shape(name,'CylinderMesh',pos,size,c,'top_radius = 0.5\nbottom_radius = 0.5\nheight = 1.0\nradial_segments = 32',parent,rot)
 def marker(self,name,pos):self.nodes.append(f'[node name="{name}" type="Marker3D" parent="."]\nposition = {vec(pos)}')
 def node(self,name,parent='.'):self.nodes.append(f'[node name="{name}" type="Node3D" parent="{parent}"]')
 def save(self,p):p.write_text('[gd_scene format=3]\n\n'+'\n\n'.join(self.ext+self.sub+self.nodes)+'\n')

cream=(.86,.78,.63);warm=(.68,.61,.48);wood=(.51,.28,.13)
# Uncooked dough states preserve the original dough geometry and distinct shapes.
s=Scene('KneadedDough');s.add('assets/ingredients/dough/F_DOUGH_DOUGH_RAW.glb','Dough',scale=(.85,.80,.85));s.save(P/'bao_kneaded.tscn')
s=Scene('ProofedDough');s.ball('Puffed',(0,.057,0),(.19,.115,.18),cream);s.save(P/'bao_proofed.tscn')
s=Scene('RolledWrapper');s.cyl('FlatSkin',(0,.009,0),(.19,.016,.19),cream);s.cyl('FoldedEdge',(.005,.018,0),(.172,.006,.17),warm);s.save(P/'bao_wrapper.tscn')
# Distinguishable mixing visuals: 2 recognizable ingredients visible separately,
# then a compact mixture in the same bowl. Original raw/cut GLBs reused.
mixes={'green':('leaf/F_LEAF_BOK_CHOY_CUT.glb','compound/F_COMPOUND_MUSHROOM_CUT.glb',(.29,.54,.23)),
       'beef':('chunk/F_CHUNK_BEEF_CUT.glb','sweep/F_SWEEP_CARROT_CUT.glb',(.57,.29,.15))}
for name,(a,b,c) in mixes.items():
 for mixed in (False,True):
  s=Scene(name.title()+'Filling')
  s.add('assets/equipment/containers/K_BOWL.glb','Bowl',scale=(.65,.65,.65))
  if mixed:
   for i in range(7):
    import math
    angle=i*2.399
    s.ball('Mixed'+str(i),(.034*math.cos(angle),.047+.005*(i%3),.032*math.sin(angle)),(.051,.033,.049),c)
   s.add('assets/ingredients/'+a,'Garnish',(.024,.064,.006),(.32,.32,.32))
  else:
   s.add('assets/ingredients/'+a,'First',(-.035,.045,0),(.55,.55,.55))
   s.add('assets/ingredients/'+b,'Second',(.033,.045,.006),(.55,.55,.55))
  s.save(P/(name+'_fill'+('' if mixed else '_unmixed')+'.tscn'))
# Native smooth mantou; four pleated bao varieties use one GLB. Shape top
# marks use different geometry as well as colour. The marks are styling, not
# extra recipe ingredients. Flower roll uses a second actual detailed GLB.
names=['mantou','pork_bao','green_bao','beef_carrot_bao','shrimp_bao','scallion_roll']
def unit(s,name,parent='.',size=1,at=(0,0,0),raw=False):
 x,y,z=at
 f=size*(.88 if raw else 1.)
 if name=='mantou':
  s.ball('Mantou'+str(s.i),(x,y+.056*f,z),(.206*f,.112*f,.165*f),warm if raw else cream,parent)
  s.cyl('FlatBase'+str(s.i),(x,y+.015*f,z),(.156*f,.022*f,.128*f),warm if raw else cream,parent)
 else:
  s.add('assets/dishes/bao/'+('flower_roll_unit.glb' if name=='scallion_roll' else 'bao_pleated_unit.glb'),'Dough'+str(s.i),at,(f,f,f),parent=parent)
  top=y+(.105 if name=='scallion_roll' else .155)*f
  c={'pork_bao':(.64,.22,.16),'green_bao':(.28,.55,.16),'beef_carrot_bao':(.89,.42,.095),'shrimp_bao':(.95,.54,.41),'scallion_roll':(.24,.55,.19)}[name]
  n={'pork_bao':1,'green_bao':3,'beef_carrot_bao':2,'shrimp_bao':4,'scallion_roll':5}[name]
  for j in range(n):
   px=x+(j-(n-1)/2)*.012*f
   if name=='beef_carrot_bao':s.box('Mark'+str(s.i),(px,top,z),(.011*f,.005*f,.016*f),c,parent,rot=(0,.6,0))
   else:s.ball('Mark'+str(s.i),(px,top,z),(.012*f,.008*f,.017*f),c,parent)
for name in names:
 for raw in (True,False):
  s=Scene(('Raw' if raw else 'Hot')+name.title().replace('_',''))
  unit(s,name,raw=raw)
  s.save(P/(('raw_' if raw else 'hot_')+name+'.tscn'))
 s=Scene(name.title().replace('_','')+'Dish')
 s.add('assets/equipment/containers/K_PLATE.glb','Porcelain')
 # Scaled trio is just presentation for exactly one order. No count or state duplication.
 for i,(x,z) in enumerate([(-.053,-.028),(.053,-.028),(0,.055)]):
  unit(s,name,size=.54,at=(x,.033,z))
 s.save(P/(name+'_dish.tscn'))
s=Scene('BurntBread');s.ball('ScorchedDough',(0,.051,0),(.18,.104,.15),(.16,.075,.036))
for i in range(5):s.ball('Char'+str(i),(-.04+i*.02,.098,.011),(.017,.009,.03),(.045,.024,.013))
s.save(P/'bao_burnt.tscn')
# Visual-only fixtures for stock counter; FoodAnchor is explicitly reused by
# the station, controlling readable placement over the actual work area.
s=Scene('ProofSlot');s.box('Box',(0,.035,0),(.92,.07,.77),wood);s.box('Cloth',(0,.077,0),(.82,.021,.64),(.83,.76,.58))
for x in (-.43,.43):s.box('Side'+str(s.i),(x,.12,0),(.045,.21,.77),wood)
for z in (-.36,.36):s.box('Rail'+str(s.i),(0,.12,z),(.92,.21,.045),wood)
for i in range(7):s.box('Pleat'+str(i),(-.36+i*.12,.092,0),(.013,.011,.59),(.74,.63,.43))
s.marker('FoodAnchor',(0,.112,0));s.save(E/'proof_slot_visual.tscn')
s=Scene('RollTable');s.box('Board',(0,.035,0),(.92,.07,.78),(.74,.49,.26));s.box('FlourCloth',(0,.078,0),(.70,.018,.57),(.89,.82,.67))
s.cyl('RollingPin',(0,.13,-.29),(.095,.59,.095),(.75,.43,.18),rot=(0,0,1.5708))
for side in (-1,1):s.cyl('Handle'+str(s.i),(side*.34,.13,-.29),(.07,.11,.07),wood,rot=(0,0,1.5708))
s.marker('FoodAnchor',(0,.095,.09));s.save(E/'roll_visual.tscn')
s=Scene('FormTable');s.box('Base',(0,.035,0),(.91,.07,.75),(.70,.40,.19))
s.cyl('CircularMold',(0,.085,.02),(.61,.038,.61),(.88,.74,.47))
s.cyl('MoldInset',(0,.106,.02),(.48,.025,.48),(.57,.35,.18))
for side in (-1,1):
 s.box('Lever'+str(s.i),(side*.34,.13,.02),(.14,.08,.10),(.34,.24,.16))
 s.ball('Grip'+str(s.i),(side*.41,.16,.02),(.10,.075,.075),(.65,.18,.13))
s.marker('FoodAnchor',(0,.13,.02));s.save(E/'form_visual.tscn')
print('BAO TSCN',len(list(P.glob('*.tscn'))),'equipment',len(list(E.glob('*.tscn'))))
