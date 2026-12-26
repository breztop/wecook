"""Explicit geometry/station plan for approved level 38 L-shaped courtyard."""
from pathlib import Path
root=Path(__file__).resolve().parents[1]/'wecook'
base=(root/'levels/level_37/kitchen.tscn').read_text()
head=base.split('[node name="Stations"')[0].replace('Kitchen37','Kitchen38').replace('levels/level_37/level_37.tres','levels/level_38/level_38.tres').replace('Vector2(6.49,2.95)','Vector2(6.49,5.31)').replace('Vector3(0,19.0,13.2)','Vector3(0,22.5,14.4)').replace('Vector3(-1.09,-0.55,0)','Vector3(-1.09,-0.55,0)')
head=head.replace('[sub_resource type="Environment"', '''[ext_resource type="PackedScene" path="res://kitchen/components/stock/pork.tscn" id="pork"]
[ext_resource type="PackedScene" path="res://kitchen/components/board.tscn" id="board"]
[ext_resource type="PackedScene" path="res://kitchen/components/bao_roll.tscn" id="roll"]
[sub_resource type="Environment"''')
t=head+'[node name="Stations" type="Node3D" parent="World"]\n'
positions=[
 ('Flour','flour','flour',-5.9,-4.72),('Knead','mix','mix',-4.72,-4.72),('ProofLeft','proof','proof1',-3.54,-4.72),('ProofRight','proof','proof2',-2.36,-4.72),
 ('Roll','roll','roll',-1.18,-2.36),('Transfer','bench','bench',0,-2.36),('Transfer2','bench','bench_2',1.18,-2.36),('Pork','pork','pork',2.36,-2.36),('Cut','board','prep',3.54,-2.36),('Pickup','bench','bench_3',4.72,-2.36),
 ('Waste','waste','waste',-4.72,2.36),('Form','form','form',-2.36,2.36),('SteamOne','steam','steam',-1.18,2.36),('SteamTwo','steam','steam_2',0,2.36),('Plates','plates','plates',1.18,2.36),('Hatch','hatch','hatch',2.36,2.36)]
for n,asset,id,x,z in positions:
 t+=f'\n[node name="{n}" parent="World/Stations" instance=ExtResource("{asset}")]\nposition = Vector3({x},0,{z})\nstation_id = &"{id}"\n'
 if asset=='hatch':t+='pass_style = 0\npass_section = 0\nstation_label = "Serve"\n'
t+='''
[node name="Motion" type="Node3D" parent="World"]
script = ExtResource("motion")
[node name="BakeryStreet" parent="World/Motion" instance=ExtResource("scenery")]
position = Vector3(0,0,-1.25)
[node name="MainDeck" type="Node3D" parent="World/Motion"]
script = ExtResource("deck")
tiles = Vector2i(11,5)
paving = "city"
style = 0
[node name="DoughWing" type="Node3D" parent="World/Motion"]
script = ExtResource("deck")
position = Vector3(-4.13,0,-4.13)
tiles = Vector2i(4,2)
paving = "oak"
style = 0
[node name="Cook" parent="World" instance=ExtResource("cook")]
cook_number = 1
[node name="Cook2" parent="World" instance=ExtResource("cook")]
cook_number = 2
'''
(root/'levels/level_38/kitchen.tscn').write_text(t)
items=[('Steamed mantou','Flour → knead → proof → shape → steam',274877906944,105),('Pork bao','Flour + pork → proof, roll, fill, steam',549755813888,135)]
times=[(0,0),(22,1),(45,0),(69,1),(92,0),(115,1),(138,1),(164,0)]
z=int(sum(items[y][3]+min(i,4)*15 for i,(_,y) in enumerate(times))*.85)//5*5
t='[gd_resource type="Resource" format=3]\n[ext_resource type="Script" path="res://kitchen/rules/kitchen_level.gd" id="rules"]\n[ext_resource type="Script" path="res://kitchen/rules/kitchen_recipe.gd" id="recipe"]\n[ext_resource type="Resource" path="res://levels/bao_shop/difficulty.tres" id="duo"]\n'
for i,(title,ingredients,mask,points) in enumerate(items):
 t+=f'[sub_resource type="Resource" id="dish{i}"]\nscript = ExtResource("recipe")\ntitle = "{title}"\ningredients = "{ingredients}"\ncomponents = {mask}\npoints = {points}\n'
t+=f'[resource]\nscript = ExtResource("rules")\nduo = ExtResource("duo")\nduration = 210.0\nticket_lifetime = 100.0\nplate_stock = 4\nauto_plates = true\nminimum_deliveries = 3\nmix_time = 4.0\nsteam_time = 8.0\nburn_grace = 24.0\nstar_scores = Vector3i({z*45//85//5*5}, {z*65//85//5*5}, {z})\nrecipes = Array[ExtResource("recipe")]([SubResource("dish0"), SubResource("dish1")])\norder_schedule = Array[Vector2i](['+', '.join(f'Vector2i({x}, {y})' for x,y in times)+'])\n'
(root/'levels/level_38/level_38.tres').write_text(t)
