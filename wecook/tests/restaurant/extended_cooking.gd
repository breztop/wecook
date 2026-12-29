extends "res://tests/restaurant/shared_cooking.gd"
# Fixture-level tests: every item is created by actual shared station actions.
func kitchen(family:int):
	var r := Rules.new(2,"practice",family)
	r.advance(Rules.Layout.SPAWNS.slice(0,2))
	return r

func cut(r, source:String):
	use(r,source)
	use(r,"board")
	process(r,"board",Menu.rules(r.s.family).chop_time)
	use(r,"board")

func heat_plate(r,machine:String,seconds:float,expected:int):
	use(r,machine)
	process(r,machine,seconds)
	# Shared mixer bowl comes back when a batter loads.
	if r.s.hands[0] == "bowl": use(r,"mixer")
	use(r,"rack")
	use(r,machine)
	check(r.s.hands[0]==Menu.key(expected),"actual plated "+Menu.key(expected)+" got "+r.s.hands[0])

func seafood():
	for dish in [I.STEAMED_CRAB_DISH,I.STEAMED_LOBSTER_DISH,I.CLAM_SOUP_DISH]:
		var r = kitchen(4)
		var source: String = {I.STEAMED_CRAB_DISH:"dirty_crab",I.STEAMED_LOBSTER_DISH:"dirty_lobster",I.CLAM_SOUP_DISH:"dirty_clam"}[dish]
		var m = r.s.stations[find(r,source)]
		check(Rules.Cooking.kind_of(source)==State.Kind.CATCH and m.item==source,"live catch initialized")
		use(r,source)
		check(m.item=="" and r.s.hands[0]==source,"catch consumed")
		r.use(1,find(r,source))
		check(r.s.hands[1]=="","second actor cannot duplicate living catch")
		use(r,"rinse")
		process(r,"rinse",State.RINSE_TIME)
		use(r,"rinse")
		check(r.s.hands[0]==Menu.key(State.RINSE_MAP[Menu.item_id(source)]),"shared cleaning")
		Rules.Cooking.tick(r.s,r.workers,State.CATCH_RESPAWN+.01)
		check(m.item==source,"catch replenished")
		if dish==I.STEAMED_CRAB_DISH:
			use(r,"board")
			process(r,"board",Menu.rules(4).chop_time)
			use(r,"board")
		var machine := "soup" if dish==I.CLAM_SOUP_DISH else "steam"
		heat_plate(r,machine,Menu.rules(4).boil_time if machine=="soup" else Menu.rules(4).steam_time,dish)

func bao():
	var r = kitchen(10)
	use(r,"flour")
	use(r,"bao_mix")
	process(r,"bao_mix",Menu.rules(10).mix_time)
	use(r,"bao_mix")
	check(r.s.hands[0]=="bao_kneaded","kneading")
	use(r,"bao_proof")
	process(r,"bao_proof",State.BAO_PROOF_TIME)
	use(r,"bao_proof")
	use(r,"bao_roll")
	process(r,"bao_roll",State.BAO_ROLL_TIME)
	use(r,"bao_roll")
	use(r,"bao_form")
	cut(r,"pork")
	use(r,"bao_form")
	use(r,"bao_form")
	check(r.s.hands[0]=="","must finish forming before picking up")
	process(r,"bao_form",State.BAO_FORM_TIME)
	use(r,"bao_form")
	check(r.s.hands[0]=="raw_pork_bao","formed pork bun")
	heat_plate(r,"steam",Menu.rules(10).steam_time,I.PORK_BAO_DISH)

func dessert():
	var r = kitchen(6)
	for ingredient in ["flour","shell"]:
		use(r,ingredient)
		use(r,"mixer")
	process(r,"mixer",Menu.rules(6).mix_time)
	use(r,"mixer")
	check(r.s.hands[0]=="raw_pancake","shared mixer")
	heat_plate(r,"griddle",Menu.rules(6).cook_time,I.PANCAKE_DISH)
	check(r.s.stations[find(r,"mixer")].item=="bowl","bowl returned to mixer")

func pasta():
	var r = kitchen(7)
	cut(r,"redfruit")
	use(r,"grill")
	process(r,"grill",Menu.rules(7).cook_time)
	use(r,"noodles")
	use(r,"stove")
	process(r,"stove",Menu.rules(7).boil_time)
	use(r,"rack")
	use(r,"stove")
	use(r,"grill")
	check(r.s.hands[0]=="tomato_pasta_dish","actual tomato pasta")
	check(r.s.stations[find(r,"stove")].item=="pot","pot returned")
	check(r.s.stations[find(r,"grill")].item=="skillet","pan returned")

func run():
	seafood()
	bao()
	dessert()
	pasta()
	print("Extended canonical meals: ",errors," failures")
	quit(int(errors!=0))
