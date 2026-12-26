"""U-shaped herb market: left dough wing, right vegetable wing, front steam."""
from pathlib import Path
r=Path(__file__).resolve().parents[1]/'wecook'
base=(r/'levels/level_38/kitchen.tscn').read_text()
s=base.split('[node name="Stations"')[0].replace('Kitchen38','Kitchen39').replace('level_38/level_38','level_39/level_39').replace('Vector2(6.49,5.31)','Vector2(7.67,5.31)').replace('Vector3(0,22.5,14.4)','Vector3(0,23.7,15.7)')
s=s.replace('[sub_resource type="Environment"', '''[ext_resource type="PackedScene" path="res://kitchen/components/stock/bok_choy.tscn" id="bok"]
[ext_resource type="PackedScene" path="res://kitchen/components/stock/mushroom.tscn" id="mush"]
[sub_resource type="Environment"''')
s+='[node name="Stations" type="Node3D" parent="World"]\n'
positions=[
('Flour','flour','flour',-7.08,-4.72),('Knead','mix','mix',-5.9,-4.72),('ProofLeft','proof','proof1',-4.72,-4.72),
('ProofRight','proof','proof2',-3.54,-2.36),('Roll','roll','roll',-2.36,-2.36),('Transfer','bench','bench',-1.18,-2.36),('Transfer2','bench','bench_2',0,-2.36),
('Pork','pork','pork',1.18,-2.36),('Cut','board','prep',2.36,-2.36),('Greens','bok','bok',4.72,-4.72),('Mushrooms','mush','mush',5.9,-4.72),('VegetableCut','board','prep2',7.08,-4.72),
('FillingMix','mix','mixfill',4.72,2.36),('Waste','waste','waste',-5.9,2.36),('Form','form','form',-3.54,2.36),('SteamOne','steam','steam',-2.36,2.36),('SteamTwo','steam','steam_2',-1.18,2.36),('Plates','plates','plates',0,2.36),('Hatch','hatch','hatch',1.18,2.36),('Finished','bench','bench_3',2.36,2.36)]
for n,a,id,x,z in positions:
 s+=f'\n[node name="{n}" parent="World/Stations" instance=ExtResource("{a}")]\nposition = Vector3({x},0,{z})\nstation_id = &"{id}"\n'
 if a=='hatch':s+='pass_style = 0\npass_section = 0\nstation_label = "Serve"\n'
s+='''[node name="Motion" type="Node3D" parent="World"]
script = ExtResource("motion")
[node name="BakeryStreet" parent="World/Motion" instance=ExtResource("scenery")]
position = Vector3(0,0,-1.35)
[node name="MainDeck" type="Node3D" parent="World/Motion"]
script = ExtResource("deck")
tiles = Vector2i(13,5)
paving = "city"
style = 0
[node name="DoughWing" type="Node3D" parent="World/Motion"]
script = ExtResource("deck")
position = Vector3(-5.9,0,-4.13)
tiles = Vector2i(3,2)
paving = "oak"
style = 0
[node name="GardenWing" type="Node3D" parent="World/Motion"]
script = ExtResource("deck")
position = Vector3(5.9,0,-4.13)
tiles = Vector2i(3,2)
paving = "oak"
style = 0
[node name="Cook" parent="World" instance=ExtResource("cook")]
cook_number = 1
[node name="Cook2" parent="World" instance=ExtResource("cook")]
cook_number = 2
'''
(r/'levels/level_39/kitchen.tscn').write_text(s)
old=(r/'levels/level_38/level_38.tres').read_text()
old=old.replace('Steamed mantou','Pork bao').replace('Flour → knead → proof → shape → steam','Flour + pork → proof, roll, fill, steam').replace('274877906944','549755813888').replace('points = 105','points = 135')
# Only second dish becomes green; create explicit rules instead of ambiguous global replacements.
head=old.split('[sub_resource')[0]
dishes=[('Pork bao','Flour + pork → proof, roll, fill, steam',1<<39,135),('Green bao','Flour + bok choy + mushroom → chop, mix, fill, steam',1<<40,160)]
for i,(title,ing,mask,pts) in enumerate(dishes):head+=f'[sub_resource type="Resource" id="dish{i}"]\nscript = ExtResource("recipe")\ntitle = "{title}"\ningredients = "{ing}"\ncomponents = {mask}\npoints = {pts}\n'
times=[(0,0),(26,1),(52,0),(78,1),(104,0),(130,1),(156,0),(181,1),(202,1)]
z=int(sum(dishes[y][3]+min(i,4)*15 for i,(_,y) in enumerate(times))*.85)//5*5
head+=f'[resource]\nscript = ExtResource("rules")\nduo = ExtResource("duo")\nduration = 240.0\nticket_lifetime = 110.0\nplate_stock = 4\nauto_plates = true\nminimum_deliveries = 3\nmix_time = 4.0\nsteam_time = 8.0\nburn_grace = 24.0\nstar_scores = Vector3i({z*45//85//5*5}, {z*65//85//5*5}, {z})\nrecipes = Array[ExtResource("recipe")]([SubResource("dish0"), SubResource("dish1")])\norder_schedule = Array[Vector2i](['+', '.join(f'Vector2i({x}, {y})' for x,y in times)+'])\n'
(r/'levels/level_39/level_39.tres').write_text(head)
