"""Build candidate Chinese street scenery; never overwrite current level layouts."""
from math import pi,sin,cos
from authoring_paths import scene_root, destination
D=scene_root()/'levels/bao_shop'
def v(p):return 'Vector3('+','.join(str(round(x,5)) for x in p)+')'
def c(p):return 'Color('+','.join(str(round(x,4)) for x in (*p,1))+')'
class City:
 def __init__(self,name):
  self.ext=[];self.sub=[];self.nodes=[f'[node name="{name}" type="Node3D"]'];self.mats={}
  self.sub=['[sub_resource type="BoxMesh" id="box"]','[sub_resource type="SphereMesh" id="sphere"]\nradius = 0.5\nheight = 1.0\nradial_segments = 16\nrings = 8','[sub_resource type="CylinderMesh" id="cylinder"]\ntop_radius = 0.5\nbottom_radius = 0.5\nheight = 1.0\nradial_segments = 14']
 def mat(self,color):
  if color not in self.mats:
   i='mat'+str(len(self.mats));self.mats[color]=i;self.sub.append(f'[sub_resource type="StandardMaterial3D" id="{i}"]\nalbedo_color = {c(color)}\nroughness = 0.82')
  return self.mats[color]
 def node(self,name,pos=(0,0,0),parent='.',scale=(1,1,1)):
  self.nodes.append(f'[node name="{name}" type="Node3D" parent="{parent}"]\nposition = {v(pos)}\nscale = {v(scale)}')
 def shape(self,name,p,size,color,parent='.',rot=(0,0,0),shape='box'):
  self.nodes.append(f'[node name="{name}" type="MeshInstance3D" parent="{parent}"]\nposition = {v(p)}\nscale = {v(size)}\nrotation = {v(rot)}\nmesh = SubResource("{shape}")\nmaterial_override = SubResource("{self.mat(color)}")')
 def add(self,path,name,pos,scale=(1,1,1),rot=(0,0,0),parent='.'):
  i='e'+str(len(self.ext));self.ext.append(f'[ext_resource type="PackedScene" path="res://{path}" id="{i}"]')
  self.nodes.append(f'[node name="{name}" parent="{parent}" instance=ExtResource("{i}")]\nposition = {v(pos)}\nscale = {v(scale)}\nrotation = {v(rot)}')
 def sign(self,name,text,p,parent='.'):
  if not any('Chinese.otf' in x for x in self.ext):self.ext.append('[ext_resource type="FontFile" path="res://assets/ui/fonts/Chinese.otf" id="font"]')
  self.nodes.append(f'[node name="{name}" type="Label3D" parent="{parent}"]\ntext = "{text}"\nfont = ExtResource("font")\nfont_size = 36\npixel_size = 0.010\nmodulate = Color(1,0.81,0.40,1)\noutline_size = 3\nposition = {v(p)}')
 def save(self,path):
  destination(path, scene_root()).write_text('[gd_scene format=3]\n\n'+'\n\n'.join(self.ext+self.sub+self.nodes)+'\n')

# Reusable 3.6m wide two-story tiled-ridge Chinese storefront, front faces +Z.
def facade(name,wall,sign):
 s=City(name);stone=(.34,.33,.30);dark=(.23,.15,.11);red=(.43,.14,.10);roof=(.15,.25,.26);roof2=(.20,.31,.31);gold=(.75,.45,.16)
 s.shape('Foundation',(0,.16,0),(3.65,.34,1.65),stone)
 s.shape('Wall',(0,1.28,-.08),(3.43,2.40,1.38),wall)
 s.shape('GroundTrim',(0,.38,.67),(3.54,.22,.16),stone)
 for i,x in enumerate([-1.61,-.56,.57,1.61]):s.shape('Post'+str(i),(x,1.32,.69),(.14,2.26,.18),red)
 s.shape('UpperBeam',(0,2.43,.73),(3.54,.15,.22),dark)
 s.shape('MidBeam',(0,1.90,.73),(3.54,.13,.18),red)
 # shop doors and lattice windows
 for i,x in enumerate([-1.1,.0,1.1]):
  s.shape('Inset'+str(i),(x,1.04,.69),(.88,1.34,.13),dark)
  s.shape('Panel'+str(i),(x,1.04,.78),(.76,1.22,.08),(.53,.34,.20))
  s.shape('Paper'+str(i),(x,1.37,.835),(.66,.51,.035),(.88,.68,.38))
  for j in range(4):s.shape('Lattice'+str(i)+'_'+str(j),(x-.24+j*.16,1.37,.87),(.035,.50,.04),dark)
  s.shape('Cross'+str(i),(x,1.37,.88),(.66,.034,.045),dark)
  s.shape('Handle'+str(i),(x+.22,.84,.86),(.07,.11,.05),gold)
 # board and gold-edged sign
 s.shape('SignBorder',(0,2.08,.86),(1.84,.36,.16),gold);s.shape('SignBoard',(0,2.08,.955),(1.70,.25,.05),dark);s.sign('ShopSign',sign,(0,2.08,.994))
 # pitch & eaves with curved stepped roof tips and scored tile strips
 for side in (-1,1):
  s.shape('RoofPlane'+str(side),(0,2.63,side*.46),(3.95,.16,1.19),roof,rot=(side*.36,0,0))
  for j in range(12):
   x=-1.82+j*.33
   s.shape('Tile'+str(side)+'_'+str(j),(x,2.68,side*.49),(.28,.12,1.19),roof2,rot=(side*.36,0,0))
  s.shape('Eave'+str(side),(0,2.43,side*1.01),(4.14,.16,.17),roof)
  for edge in (-1,1):s.shape('RaisedEave'+str(side)+'_'+str(edge),(edge*2.03,2.53,side*.98),(.32,.15,.24),roof2,rot=(0,0,edge*.25))
 s.shape('Ridge',(0,2.91,0),(3.75,.17,.20),roof)
 for side in (-1,1):
  # lantern shell, ring caps, tassel and hanging cord
  x=side*1.40
  s.shape('Cord'+str(side),(x,2.25,1.0),(.025,.18,.025),dark)
  s.shape('Lantern'+str(side),(x,2.01,1.0),(.27,.32,.27),(.74,.13,.08),shape='sphere')
  for y in [1.86,2.16]:s.shape('Cap'+str(side)+'_'+str(y),(x,y,1.0),(.17,.055,.17),gold,shape='cylinder')
  s.shape('Tassel'+str(side),(x,1.74,1.0),(.045,.20,.045),gold,shape='cylinder')
  for j in range(5):
   a=j*2*pi/5;s.shape('LanternRib'+str(side)+'_'+str(j),(x+.126*cos(a),2.01,1+.126*sin(a)),(.017,.26,.017),(.60,.09,.055),shape='cylinder')
 return s
H=scene_root()/'assets/shared/architecture'
facade('BaoHouseMain',(.85,.74,.58),'面点铺').save(H/'bao_house_main.tscn')
for name,rootname,wall,sign in [('bao_house_tea','BaoHouseTea',(.73,.78,.61),'早茶'),('bao_house_flour','BaoHouseFlour',(.79,.65,.49),'磨坊')]:
 destination(H/(name+'.tscn'),scene_root()).write_text(
  '[gd_scene format=3]\n\n[ext_resource type="PackedScene" path="res://assets/shared/architecture/bao_house_main.tscn" id="facade"]\n\n'
  f'[sub_resource type="StandardMaterial3D" id="wall"]\nalbedo_color = {c(wall)}\nroughness = 0.82\n\n'
  f'[node name="{rootname}" instance=ExtResource("facade")]\n\n'
  '[node name="Wall" parent="." index="1"]\nmaterial_override = SubResource("wall")\n\n'
  f'[node name="ShopSign" parent="." index="38"]\ntext = "{sign}"\n')
s=City('BaoMarketScenery')
s.shape('StreetGround',(0,-.48,0),(21,.32,16),(.45,.39,.32))
# Pavers at background and outside playable deck edges, not walkable platform.
for row in range(3):
 for j in range(15):
  x=(j-7)*1.12+(.56 if row%2 else 0)
  s.shape('Stone'+str(row)+'_'+str(j),(x,-.31,-4.35-row*.64),(1.06,.05,.59),(.57+.025*((j+row)%3),.50,.42))
for i,(x,z,sc,house) in enumerate([(-5.25,-6.35,1.05,'bao_house_flour'),(-.8,-6.68,1.18,'bao_house_main'),(3.75,-6.35,1.,'bao_house_tea'),(7.8,-5.70,.87,'bao_house_main')]):
 s.add('assets/shared/architecture/'+house+'.tscn','Shop'+str(i),(x,-.20,z+.30),(sc,sc,sc))
# Crates, plant pots, paper decorations and street stools live outside gameplay.
for i,x in enumerate([-7.1,-4.9,1.2,5.5,8.3]):
 s.shape('Crate'+str(i),(x,.20,-4.62),(.52,.40,.48),(.50,.29,.13))
 for j in range(3):s.shape('Slat'+str(i)+'_'+str(j),(x,.07+j*.13,-4.36),(.50,.025,.025),(.70,.45,.21))
 s.shape('BambooBasket'+str(i),(x+.62,.18,-4.62),(.42,.35,.42),(.62,.40,.16),shape='cylinder')
for side in (-1,1):
 for i in range(3):
  x=side*(6.8+i*.52);z=-1.8+i*1.5
  s.shape('Planter'+str(side)+'_'+str(i),(x,.16,z),(.42,.36,.42),(.49,.27,.17),shape='cylinder')
  for j in range(4):
   a=j*pi/2;s.shape('Leaf'+str(side)+'_'+str(i)+'_'+str(j),(x+.11*cos(a),.43,z+.11*sin(a)),(.19,.51,.10),(.25,.49,.21),rot=(0,a,.38),shape='sphere')
 # irregular low sidewalk boundary (not an artificial play route)
 for i in range(5):s.shape('FrontKerb'+str(side)+'_'+str(i),(side*(3.8+i*.56),-.015,4.40+.08*sin(i)),(.51,.18,.49),(.62,.53,.43))
# Rear and foreground market details: woven crates, small fruit/bun stall and
# tile-lined pathway set beneath playable raised deck.
for side in [-1,1]:
 for j in range(7):
  x=side*(.55+j*1.13)
  s.shape('FrontStreetPaver'+str(side)+'_'+str(j),(x,-.29,3.5+.10*sin(j)),(1.07,.06,.62),(.58,.50,.42))
 for i in range(3):
  x=side*(6.65+i*.53)
  s.shape('SidePost'+str(side)+'_'+str(i),(x,.22,-.55+i*1.12),(.12,.75,.12),(.31,.17,.10))
  s.shape('SideRail'+str(side)+'_'+str(i),(x,.49,-.02+i*1.12),(.12,.11,1.12),(.51,.27,.12))
 for i in range(4):
  x=side*(4.55+i*.48)
  s.shape('BoundaryStone'+str(side)+'_'+str(i),(x,-.12,3.07),(.46,.32,.30),(.51,.44,.37))
 # stacks of decorative sacks and basket crates beside the street
 for j in range(3):
  x=side*(7.35+.25*j)
  s.shape('FlourSack'+str(side)+'_'+str(j),(x,.10,2.45),(.39,.65,.33),(.75,.65,.47),shape='sphere')
  s.shape('SackTie'+str(side)+'_'+str(j),(x,.40,2.45),(.10,.08,.10),(.43,.26,.14),shape='cylinder')
s.save(D/'bao_market_scenery.tscn')
