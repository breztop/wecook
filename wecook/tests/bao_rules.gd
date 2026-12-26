extends SceneTree
const State := preload("res://kitchen/rules/kitchen_state.gd")
const Recipe := State.Recipe
const Item := State.Item
const Kind := State.Kind
const Pass := preload("res://kitchen/rules/food_pass.gd")
var s: State
var checks:=0
var fails:=0
func _initialize(): call_deferred("_run")
func check(ok:bool,label:String)->void:
	checks+=1
	if not ok:
		fails+=1
		push_error("BAO_FAIL "+label)
func use(actor:int,id:StringName)->void:
	check(s.can_use(actor,id),"can use "+str(id))
	s.interact(actor,id)
func hold(actor:int,id:StringName,t:float)->void:
	s.advance(t+.001,{actor:id})
func proof(actor:int,target:StringName)->void:
	use(actor,&"flour");use(actor,&"mix");hold(actor,&"mix",s.rules.mix_time);use(actor,&"mix")
	check(s.held_item(actor)==Item.BAO_KNEADED,"kneaded")
	use(actor,target)
	check(not s.can_use(actor,target),"unripe cannot collect")
	s.advance(State.BAO_PROOF_TIME+.001,{})
	check(s.slots[target].item==Item.BAO_PROOFED,"proof complete")
func serve(actor:int,raw:Item,hot:Item,dish:Item)->void:
	check(s.held_item(actor)==raw,"raw shape ready")
	check(s.matching_order(raw)==-1,"raw not eligible for hatch")
	use(actor,&"steam")
	s.advance(s.rules.steam_time+.001,{})
	check(s.slots[&"steam"].item==hot,"steamed")
	use(actor,&"plates");use(actor,&"steam")
	check(s.held_item(actor)==dish,"plated")
	use(actor,&"hatch")
func _run():
	var rules:=State.Rules.new()
	rules.duration=240;rules.ticket_lifetime=200;rules.auto_plates=true;rules.plate_stock=0;rules.minimum_deliveries=2;rules.star_scores=Vector3i(50,100,180)
	for pair in [[Recipe.MANTOU,"Mantou"],[Recipe.PORK_BAO,"Pork bao"]]:
		var r:=Recipe.new();r.components=pair[0];r.title=pair[1];r.ingredients="Flour";r.points=100
		rules.recipes.append(r)
	rules.order_schedule=[Vector2i(0,0),Vector2i(1,1)]
	check(rules.validation_error().is_empty(),"valid recipes with high masks")
	s=State.new(rules)
	for row in [[&"flour",Kind.CRATE,Item.FLOUR],[&"pork",Kind.CRATE,Item.PORK],[&"mix",Kind.BAO_MIX,Item.EMPTY],[&"proof1",Kind.BAO_PROOF,Item.EMPTY],[&"proof2",Kind.BAO_PROOF,Item.EMPTY],[&"roll",Kind.BAO_ROLL,Item.EMPTY],[&"form",Kind.BAO_FORM,Item.EMPTY],[&"prep",Kind.PREP,Item.EMPTY],[&"steam",Kind.STEAM,Item.EMPTY],[&"plates",Kind.PLATES,Item.EMPTY],[&"hatch",Kind.HATCH,Item.EMPTY],[&"trash",Kind.TRASH,Item.EMPTY],[&"bench",Kind.COUNTER,Item.EMPTY]]:
		s.register_station(row[0],row[1],row[2])
	s.start([1,2])
	proof(1,&"proof1")
	use(2,&"proof1")
	s.interact(1,&"proof1")
	check(s.held_item(2)==Item.BAO_PROOFED and s.held_item(1)==Item.EMPTY,"exclusive handoff")
	s.advance(10,{})
	check(s.held_item(2)==Item.BAO_PROOFED,"mature dough does not expire")
	use(2,&"form");hold(2,&"form",State.BAO_FORM_TIME);use(2,&"form")
	serve(2,Item.RAW_MANTOU,Item.HOT_MANTOU,Item.MANTOU_DISH)
	proof(1,&"proof2");use(1,&"proof2")
	check(not s.can_use(1,&"steam"),"unformed dough rejected by steam")
	use(1,&"roll");hold(1,&"roll",State.BAO_ROLL_TIME);use(1,&"roll")
	check(s.held_item(1)==Item.BAO_WRAPPER,"wrapper formed")
	use(1,&"form")
	use(2,&"pork");use(2,&"prep");hold(2,&"prep",s.rules.chop_time);use(2,&"prep")
	check(s.held_item(2)==Item.CUT_PORK,"pork cut")
	var parcel:=Pass.Parcel.new();parcel.owner=2
	var flight:=Pass.new();check(flight.launch(s,parcel),"throw new ID");check(parcel.item==Item.CUT_PORK,"throw preserves ID")
	check(flight.collect(s,2,flight.serial),"collect")
	use(2,&"form")
	s.interact(1,&"form")
	check(s.held_item(1)==Item.EMPTY,"unfinished bao cannot be picked")
	hold(1,&"form",State.BAO_FORM_TIME);use(1,&"form")
	serve(1,Item.RAW_PORK_BAO,Item.HOT_PORK_BAO,Item.PORK_BAO_DISH)
	check(s.served==2,"both players served")
	check(State.ITEM_NAMES.size()==285,"append-only state registry")
	print("BAO_RULES ",checks," checks ",fails," failures served=",s.served)
	quit(int(fails>0))
