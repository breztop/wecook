extends SceneTree
const Game:=preload("res://game/game.gd")
const Kitchen:=Game.Kitchen
const S:=Kitchen.State
const I:=S.Item
const Sync:=preload("res://network/kitchen_sync.gd")
const Pass:=preload("res://kitchen/rules/food_pass.gd")
const V:=preload("res://kitchen/world/kitchen_item_view.gd")
var room:Kitchen
var checks:=0
var fails:=0
var moves:=0
func _initialize():call_deferred("_run")
func check(ok:bool,label:String)->void:
	checks+=1
	if not ok:fails+=1;push_error("BAO41_FAIL "+label)
func walk(actor:int,target:Vector3)->bool:
	var cook:=room.cooks[actor]
	for i in 300:
		var diff:=target-cook.position;diff.y=0
		if diff.length()<.10:
			cook.velocity=Vector3.ZERO
			return true
		if room.fallen(actor):break
		room.drive_actor(actor,Vector2(diff.x,diff.z).normalized()*minf(1.0,diff.length()*6),1.0/60.0)
		room.advance_work(1.0/60.0,{})
		moves+=1
		await physics_frame
	check(false,"walk %d to %s from %s"%[actor,target,cook.position])
	return false
func go(actor:int,id:StringName)->bool:
	var station:=room.stations[id]
	var zsign:=1.0 if station.position.z<0 else -1.0
	if id==&"crimp":zsign=-1.0 if actor==1 else 1.0
	var at:=station.position+Vector3(0,0,zsign*(station.reach_size.y*.5+.42))
	var cook:=room.cooks[actor]
	var lane:float=signf(at.z)*1.18
	if absf(cook.position.x)<2.0 and signf(cook.position.z)!=signf(lane):
		if not await walk(actor,Vector3(-2.65,0,cook.position.z)):return false
	if not await walk(actor,Vector3(cook.position.x,0,lane)):return false
	if not await walk(actor,Vector3(at.x,0,lane)):return false
	if not await walk(actor,at):return false
	cook.face(Vector3(0,0,-zsign))
	return true
func use(actor:int,id:StringName,hold:=0.0)->bool:
	if not await go(actor,id):return false
	var ok:=room.state.can_use(actor,id) and room.try_interact(actor,id)
	check(ok,"use "+id)
	if hold>0 and ok:
		room.advance_work(hold+.012,{actor:id})
		room.refresh_world()
		await physics_frame
	return ok
func prep(actor:int,proof:StringName)->bool:
	if not await use(actor,&"flour"):return false
	if not await use(actor,&"mix",room.state.rules.mix_time):return false
	if not await use(actor,&"mix"):return false
	check(room.state.held_item(actor)==I.BAO_KNEADED,"kneaded from actual crate")
	if not await use(actor,proof):return false
	room.advance_work(S.BAO_PROOF_TIME+.01,{})
	await physics_frame
	check(room.state.slots[proof].item==I.BAO_PROOFED,"proof matured in independent slot")
	return true
func filled_delivery(actor:int,proof:StringName,steam:StringName,ingredients:Array,board:StringName,fill:int,raw:int,dish:int)->bool:
	if not await use(actor,proof):return false
	if not await use(actor,&"roll",S.BAO_ROLL_TIME):return false
	if not await use(actor,&"roll"):return false
	var form:StringName=&"form" if raw==I.RAW_SCALLION_ROLL else &"crimp"
	if not await use(actor,form):return false
	if not await walk(actor,Vector3(-6.6,0,-1.18)):return false
	var other:=3-actor
	for ingredient in ingredients:
		if not await use(other,ingredient):return false
		if not await use(other,board,room.state.rules.chop_time):return false
		if not await use(other,board):return false
		if ingredients.size()>1:
			if not await use(other,&"mixfill"):return false
	if ingredients.size()>1:
		if not await use(other,&"mixfill",room.state.rules.mix_time):return false
		if not await use(other,&"mixfill"):return false
	check(room.state.held_item(other)==fill,"actual filling prepared")
	if not await use(other,form):return false
	if form==&"crimp":
		check(int(room.state.slots[form].timer)==0,"crimp starts unpressed")
		# Direct state call cannot extract an incomplete bun.
		room.state.interact(other,form)
		check(room.state.held_item(other)==I.EMPTY and room.state.slots[form].item==raw,"unpressed pickup denied")
		if not await use(other,form):return false
		check(int(room.state.slots[form].timer)==2,"south press")
		if not await use(other,form):return false
		check(int(room.state.slots[form].timer)==2,"same side idempotent")
		if not await use(actor,form):return false
		check(int(room.state.slots[form].timer)==3,"north completes")
		if not await use(actor,form):return false
		if not await walk(other,Vector3(6.7,0,1.18)):return false
	else:
		if not await walk(other,Vector3(room.cooks[other].position.x,0,1.18)):return false
		if not await walk(other,Vector3(6.7,0,1.18)):return false
		if not await use(actor,form,S.BAO_FORM_TIME):return false
		if not await use(actor,form):return false
	check(room.state.held_item(actor)==raw,"bun formed")
	if not await use(actor,steam):return false
	room.advance_work(room.state.rules.steam_time+.02,{})
	if not await use(actor,&"plates"):return false
	if not await use(actor,steam):return false
	check(room.state.held_item(actor)==dish,"bun plated")
	if room.state.matching_order(dish)<0:room.advance_work(24.0,{})
	return await use(actor,&"hatch")
func _run():
	var game:Game=load("res://game/game.tscn").instantiate()
	game.campaign_path="";game.audio.silent=true;root.add_child(game)
	await process_frame
	game._select_level(40);game._start_shift(true)
	room=game.kitchen;room.set_physics_process(false)
	await physics_frame
	check(room.scene_file_path=="res://levels/level_41/kitchen.tscn","real catalog selection")
	check(room.state.rules.duration==300 and room.level_rules.recipes.size()==3 and room.co_op,"300s and three dishes")
	check(room.state.rules.validation_error().is_empty(),"rules")
	check(room.stations[&"proof1"].kind==S.Kind.BAO_PROOF and room.stations[&"proof2"].kind==S.Kind.BAO_PROOF,"two explicit proof slots")
	var a:=await prep(1,&"proof1")
	if a:a=await filled_delivery(1,&"proof1",&"steam",[&"onion"],&"prep_onion",I.CUT_SPRING_ONION,I.RAW_SCALLION_ROLL,I.SCALLION_ROLL_DISH)
	var b:=a and await prep(1,&"proof2")
	if b:b=await filled_delivery(1,&"proof2",&"steam_2",[&"pork"],&"prep",I.CUT_PORK,I.RAW_PORK_BAO,I.PORK_BAO_DISH)
	var c:=b and await prep(1,&"proof1")
	if c:c=await filled_delivery(1,&"proof1",&"steam",[&"beef",&"carrot"],&"prep",I.BEEF_FILL,I.RAW_BEEF_CARROT_BAO,I.BEEF_CARROT_BAO_DISH)
	check(a and b and c and room.state.served==3,"2 players actual cross-handoff deliveries")
	check(V.misses==0,"no cache miss during gameplay")
	print("BAO41_GAME seconds=",room.state.elapsed," served=",room.state.served," moves=",moves," cache=",V.FOOD.size())
	check(room.motion.decks.size()==1,"real central press deck connected deck")
	print("BAO41_FLOW ",checks," checks ",fails," failures")
	game.queue_free();await process_frame;quit(int(fails>0))
