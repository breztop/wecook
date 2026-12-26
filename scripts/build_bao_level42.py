"""Three connected working courts for the six-menu final steam banquet."""
from pathlib import Path
r=Path(__file__).resolve().parents[1]/'wecook'
s=(r/'levels/level_41/kitchen.tscn').read_text().split('[node name="Stations"')[0].replace('Kitchen41','Kitchen42').replace('level_41/level_41','level_42/level_42').replace('Vector2(7.67,5.31)','Vector2(8.85,6.49)').replace('Vector3(0,24.8,16.5)','Vector3(0,29.5,19.1)').replace('Vector3(-3.54,0.025,0)','Vector3(-5.9,0.025,0)').replace('Vector3(3.54,0.025,0)','Vector3(5.9,0.025,0)')
s+='[node name="Stations" type="Node3D" parent="World"]\n'
pos=[('Flour','flour','flour',-8.26,-3.54),('Knead','mix','mix',-7.08,-3.54),('ProofLeft','proof','proof1',-5.90,-3.54),('ProofRight','proof','proof2',-4.72,-3.54),('Roll','roll','roll',-3.54,-3.54),('Green','bok','bok',3.54,-5.90),('Mushroom','mush','mush',4.72,-5.90),('Beef','beef','beef',5.90,-5.90),('Carrot','carrot','carrot',7.08,-5.90),('Shrimp','shrimp','shrimp',8.26,-5.90),('Pork','pork','pork',7.08,-3.54),('Onion','onion','onion',8.26,-3.54),('Waste','waste','waste',-8.26,1.18),('Form','form','form',-7.08,1.18),('FormTwo','form','form2',-5.90,1.18),('Transfer','bench','bench',-4.72,1.18),('Cut','board','prep',4.72,1.18),('CutTwo','board','prep2',5.90,1.18),('FillingMix','mix','mixfill',7.08,1.18),('FillingMixTwo','mix','mixfill2',8.26,1.18),('SteamOne','steam','steam',-2.36,4.72),('SteamTwo','steam','steam_2',-1.18,4.72),('Plates','plates','plates',0,4.72),('Hatch','hatch','hatch',1.18,4.72),('Ready','bench','bench_3',2.36,4.72),('Trash','waste','waste2',3.54,4.72),('Plates2','plates','plates2',4.72,4.72)]
for n,a,id,x,z in pos:
 s+=f'\n[node name="{n}" parent="World/Stations" instance=ExtResource("{a}")]\nposition = Vector3({x},0,{z})\nstation_id = &"{id}"\n'
 if a=='hatch':s+='pass_style = 0\npass_section = 0\nstation_label = "Serve"\n'
s+='''[node name="Motion" type="Node3D" parent="World"]
script = ExtResource("motion")
[node name="BakeryStreet" parent="World/Motion" instance=ExtResource("scenery")]
position = Vector3(0,0,-3.45)
scale = Vector3(1.12,1,1.12)
'''
for n,x,z,w,h,pav in [('DoughCourt',-5.90,-1.18,5,5,'city'),('FillingCourt',5.90,-1.18,5,5,'city'),('StockWing',5.90,-5.31,5,2,'oak'),('HandoffBridge',0,-1.18,5,1,'oak'),('SteamCourt',0,3.54,15,3,'city')]:
 s+=f'[node name="{n}" type="Node3D" parent="World/Motion"]\nscript = ExtResource("deck")\nposition = Vector3({x},0,{z})\ntiles = Vector2i({w},{h})\npaving = "{pav}"\nstyle = 0\n'
s+='''[node name="Cook" parent="World" instance=ExtResource("cook")]
cook_number = 1
[node name="Cook2" parent="World" instance=ExtResource("cook")]
cook_number = 2
'''
(r/'levels/level_42/kitchen.tscn').write_text(s)
head=(r/'levels/level_41/level_41.tres').read_text().split('[sub_resource')[0]
dishes=[('Steamed mantou','Flour → knead → proof → shape → steam',1<<38,105),('Pork bao','Flour + pork → proof, roll, fill, steam',1<<39,135),('Green bao','Flour + bok choy + mushroom → chop, mix, fill, steam',1<<40,160),('Beef carrot bao','Flour + beef + carrot → chop, mix, fill, steam',1<<41,170),('Shrimp bao','Flour + shrimp → chop, fill, steam',1<<42,150),('Scallion roll','Flour + scallion → chop, roll, shape, steam',1<<43,150)]
for i,(title,ing,mask,pts) in enumerate(dishes):head+=f'[sub_resource type="Resource" id="dish{i}"]\nscript = ExtResource("recipe")\ntitle = "{title}"\ningredients = "{ing}"\ncomponents = {mask}\npoints = {pts}\n'
times=[(0,0),(23,1),(46,2),(69,3),(92,4),(115,5),(138,0),(161,3),(184,4),(207,2),(230,1),(253,5),(276,3),(299,2),(320,5)]
z=int(sum(dishes[y][3]+min(i,4)*15 for i,(_,y) in enumerate(times))*.85)//5*5
head+=f'[resource]\nscript = ExtResource("rules")\nduo = ExtResource("duo")\nduration = 360.0\nticket_lifetime = 150.0\nplate_stock = 4\nauto_plates = true\nminimum_deliveries = 5\nmix_time = 4.0\nsteam_time = 8.0\nburn_grace = 24.0\nstar_scores = Vector3i({z*45//85//5*5}, {z*65//85//5*5}, {z})\nrecipes = Array[ExtResource("recipe")](['+', '.join(f'SubResource("dish{i}")' for i in range(len(dishes)))+'])\norder_schedule = Array[Vector2i](['+', '.join(f'Vector2i({x}, {y})' for x,y in times)+'])\n'
(r/'levels/level_42/level_42.tres').write_text(head)
