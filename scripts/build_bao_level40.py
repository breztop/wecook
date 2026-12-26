"""Two irregular city gate courtyards linked by two narrow static walkways."""
from pathlib import Path
r=Path(__file__).resolve().parents[1]/'wecook'
base=(r/'levels/level_39/kitchen.tscn').read_text()
s=base.split('[node name="Stations"')[0].replace('Kitchen39','Kitchen40').replace('level_39/level_39','level_40/level_40')
s=s.replace('[sub_resource type="Environment"', '''[ext_resource type="PackedScene" path="res://kitchen/components/stock/beef.tscn" id="beef"]
[ext_resource type="PackedScene" path="res://kitchen/components/stock/carrot.tscn" id="carrot"]
[ext_resource type="PackedScene" path="res://kitchen/components/stock/shrimp.tscn" id="shrimp"]
[sub_resource type="Environment"''')
s+='[node name="Stations" type="Node3D" parent="World"]\n'
pos=[('Flour','flour','flour',-7.08,-2.36),('Knead','mix','mix',-5.90,-2.36),('ProofLeft','proof','proof1',-4.72,-2.36),('ProofRight','proof','proof2',-3.54,-2.36),('Roll','roll','roll',-2.36,-2.36),('Green','bok','bok',2.36,-4.72),('Mushroom','mush','mush',3.54,-4.72),('Mince','board','prep',4.72,-4.72),('Beef','beef','beef',5.90,-2.36),('Carrot','carrot','carrot',7.08,-2.36),('Shrimp','shrimp','shrimp',4.72,-2.36),('ShrimpBoard','board','prep2',3.54,-2.36),('FillingMix','mix','mixfill',2.36,-2.36),('Waste','waste','waste',-7.08,2.36),('Form','form','form',-5.90,2.36),('Ready','bench','bench',-4.72,2.36),('Transfer','bench','bench_2',-2.36,2.36),('SteamOne','steam','steam',2.36,2.36),('SteamTwo','steam','steam_2',3.54,2.36),('Plates','plates','plates',4.72,2.36),('Hatch','hatch','hatch',5.90,2.36),('Finished','bench','bench_3',7.08,2.36)]
# Right upper extension must not be separated by the north perimeter counter row.
# Move all ingredient stocks and the second prep to upper extension's far row,
# and leave its entry x2.36..4.72 clear.
pos=[(n,a,i,x+0,z) for n,a,i,x,z in pos if n not in ['Shrimp','ShrimpBoard','FillingMix']]
pos.extend([('Shrimp','shrimp','shrimp',-4.72,2.36),('ShrimpBoard','board','prep2',7.08,0),('FillingMix','mix','mixfill',5.90,0)])
# Right upper wing lanes via x2.36 or 3.54. Keep two side appliances on rear edges instead:
pos=[(n,a,i,x,z) for n,a,i,x,z in pos if n not in ['ShrimpBoard','FillingMix']]
pos.extend([('ShrimpBoard','board','prep2',7.08,2.36),('FillingMix','mix','mixfill',-3.54,2.36)])
pos=[v for v in pos if v[0] not in ['Finished','Ready']]
for n,a,id,x,z in pos:
 s+=f'\n[node name="{n}" parent="World/Stations" instance=ExtResource("{a}")]\nposition = Vector3({x},0,{z})\nstation_id = &"{id}"\n'
 if a=='hatch':s+='pass_style = 0\npass_section = 0\nstation_label = "Serve"\n'
s+='''[node name="Motion" type="Node3D" parent="World"]
script = ExtResource("motion")
[node name="BakeryStreet" parent="World/Motion" instance=ExtResource("scenery")]
position = Vector3(0,0,-1.35)
'''
for n,x,z,w,h,pav in [('DoughCourt',-4.72,0,5,5,'city'),('HotCourt',4.72,0,5,5,'city'),('HerbCourt',3.54,-4.13,3,2,'oak'),('NorthBridge',0,-1.18,3,1,'oak'),('SouthBridge',0,1.18,3,1,'oak')]:
 s+=f'[node name="{n}" type="Node3D" parent="World/Motion"]\nscript = ExtResource("deck")\nposition = Vector3({x},0,{z})\ntiles = Vector2i({w},{h})\npaving = "{pav}"\nstyle = 0\n'
s+='''[node name="Cook" parent="World" instance=ExtResource("cook")]
cook_number = 1
[node name="Cook2" parent="World" instance=ExtResource("cook")]
cook_number = 2
'''
(r/'levels/level_40/kitchen.tscn').write_text(s)
head=(r/'levels/level_39/level_39.tres').read_text().split('[sub_resource')[0]
dishes=[('Green bao','Flour + bok choy + mushroom → chop, mix, fill, steam',1<<40,160),('Beef carrot bao','Flour + beef + carrot → chop, mix, fill, steam',1<<41,170),('Shrimp bao','Flour + shrimp → chop, fill, steam',1<<42,150)]
for i,(title,ing,mask,pts) in enumerate(dishes):head+=f'[sub_resource type="Resource" id="dish{i}"]\nscript = ExtResource("recipe")\ntitle = "{title}"\ningredients = "{ing}"\ncomponents = {mask}\npoints = {pts}\n'
times=[(0,0),(24,1),(48,2),(72,0),(96,1),(120,2),(145,0),(169,1),(193,2),(218,0),(240,1)]
z=int(sum(dishes[y][3]+min(i,4)*15 for i,(_,y) in enumerate(times))*.85)//5*5
head+=f'[resource]\nscript = ExtResource("rules")\nduo = ExtResource("duo")\nduration = 270.0\nticket_lifetime = 120.0\nplate_stock = 4\nauto_plates = true\nminimum_deliveries = 3\nmix_time = 4.0\nsteam_time = 8.0\nburn_grace = 24.0\nstar_scores = Vector3i({z*45//85//5*5}, {z*65//85//5*5}, {z})\nrecipes = Array[ExtResource("recipe")]([SubResource("dish0"), SubResource("dish1"), SubResource("dish2")])\norder_schedule = Array[Vector2i](['+', '.join(f'Vector2i({x}, {y})' for x,y in times)+'])\n'
(r/'levels/level_40/level_40.tres').write_text(head)
