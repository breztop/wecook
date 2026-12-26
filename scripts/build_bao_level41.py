"""Lantern alley with a central press accessible from two opposite sides."""
from pathlib import Path
r=Path(__file__).resolve().parents[1]/'wecook'
s=(r/'levels/level_40/kitchen.tscn').read_text().split('[node name="Stations"')[0].replace('Kitchen40','Kitchen41').replace('level_40/level_40','level_41/level_41').replace('Vector3(0,23.7,15.7)','Vector3(0,24.8,16.5)').replace('Color(0.49,0.62,0.68,1)','Color(0.34,0.43,0.55,1)').replace('ambient_light_energy = 0.37','ambient_light_energy = 0.46')
s=s.replace('[sub_resource type="Environment"', '''[ext_resource type="PackedScene" path="res://kitchen/components/stock/spring_onion.tscn" id="onion"]
[ext_resource type="PackedScene" path="res://kitchen/components/bao_crimp.tscn" id="crimp"]
[sub_resource type="Environment"''')
s+='[node name="Stations" type="Node3D" parent="World"]\n'
pos=[('Flour','flour','flour',-7.08,-3.54),('Knead','mix','mix',-5.90,-3.54),('ProofLeft','proof','proof1',-4.72,-3.54),('ProofRight','proof','proof2',-3.54,-3.54),('Roll','roll','roll',-2.36,-3.54),('Onion','onion','onion',-1.18,-3.54),('ScallionBoard','board','prep_onion',0,-3.54),('Pork','pork','pork',1.18,-3.54),('Beef','beef','beef',3.54,-3.54),('Carrot','carrot','carrot',4.72,-3.54),('Cut','board','prep',5.90,-3.54),('Transfer','bench','bench',-1.18,0),('Crimp','crimp','crimp',0,0),('Transfer2','bench','bench_2',1.18,0),('Waste','waste','waste',-7.08,3.54),('Form','form','form',-5.90,3.54),('FillingMix','mix','mixfill',-4.72,3.54),('SteamOne','steam','steam',-2.36,3.54),('SteamTwo','steam','steam_2',-1.18,3.54),('Plates','plates','plates',0,3.54),('Hatch','hatch','hatch',1.18,3.54),('Finished','bench','bench_3',2.36,3.54)]
for n,a,id,x,z in pos:
 s+=f'\n[node name="{n}" parent="World/Stations" instance=ExtResource("{a}")]\nposition = Vector3({x},0,{z})\nstation_id = &"{id}"\n'
 if a=='hatch':s+='pass_style = 0\npass_section = 0\nstation_label = "Serve"\n'
s+='''[node name="Motion" type="Node3D" parent="World"]
script = ExtResource("motion")
[node name="BakeryStreet" parent="World/Motion" instance=ExtResource("scenery")]
position = Vector3(0,0,-2.35)
[node name="MainDeck" type="Node3D" parent="World/Motion"]
script = ExtResource("deck")
tiles = Vector2i(13,7)
paving = "city"
style = 0
[node name="LanternWarm" type="OmniLight3D" parent="World"]
position = Vector3(0,3.2,-2.5)
light_color = Color(1,0.61,0.23,1)
light_energy = 0.8
omni_range = 12.0
[node name="Cook" parent="World" instance=ExtResource("cook")]
cook_number = 1
[node name="Cook2" parent="World" instance=ExtResource("cook")]
cook_number = 2
'''
(r/'levels/level_41/kitchen.tscn').write_text(s)
head=(r/'levels/level_40/level_40.tres').read_text().split('[sub_resource')[0]
dishes=[('Scallion roll','Flour + scallion → chop, roll, shape, steam',1<<43,150),('Pork bao','Flour + pork → proof, roll, fill, steam',1<<39,135),('Beef carrot bao','Flour + beef + carrot → chop, mix, fill, steam',1<<41,170)]
for i,(title,ing,mask,pts) in enumerate(dishes):head+=f'[sub_resource type="Resource" id="dish{i}"]\nscript = ExtResource("recipe")\ntitle = "{title}"\ningredients = "{ing}"\ncomponents = {mask}\npoints = {pts}\n'
times=[(0,0),(24,1),(48,2),(72,0),(96,1),(120,2),(145,0),(169,1),(193,2),(218,0),(244,1),(268,2)]
z=int(sum(dishes[y][3]+min(i,4)*15 for i,(_,y) in enumerate(times))*.85)//5*5
head+=f'[resource]\nscript = ExtResource("rules")\nduo = ExtResource("duo")\nduration = 300.0\ncrimp_required = true\nticket_lifetime = 130.0\nplate_stock = 4\nauto_plates = true\nminimum_deliveries = 4\nmix_time = 4.0\nsteam_time = 8.0\nburn_grace = 24.0\nstar_scores = Vector3i({z*45//85//5*5}, {z*65//85//5*5}, {z})\nrecipes = Array[ExtResource("recipe")]([SubResource("dish0"), SubResource("dish1"), SubResource("dish2")])\norder_schedule = Array[Vector2i](['+', '.join(f'Vector2i({x}, {y})' for x,y in times)+'])\n'
(r/'levels/level_41/level_41.tres').write_text(head)
