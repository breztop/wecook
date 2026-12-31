extends SceneTree
const Rules = preload("res://modes/restaurant/rules/restaurant.gd")
const E = Rules.Economy
const Layout = Rules.Layout
const Map = Rules.Map
const Game = preload("res://modes/restaurant/game/game.tscn")
var errors := 0
var checks := 0
func _initialize():run.call_deferred()
func check(ok:bool,what:String):
	checks+=1
	if not ok:
		errors+=1
		push_error(what)
func find(s,kind:String)->int:
	return s.stations.find_custom(func(m):return m.kind==kind)
func sale(s,id:int,players:Array)->String:
	return E.manage(s,"sell","",id,players)
func run():
	var r=Rules.new(2,"practice",2,1,0,1)
	var s=r.s
	var players=Layout.SPAWNS.slice(0,2)
	var cash:int=s.money
	var cost:int=s.cost
	for kind in ["rack","sink","trash"]:
		var id:=find(s,kind)
		check(id>=0,"fixture exists "+kind)
		check(sale(s,id,players)!="已回收" and s.money==cash and s.cost==cost,"last necessary fixture protected "+kind)
	check(r.buy("washer",players)=="已购买","alternative wash fixture purchase")
	check(sale(s,find(s,"sink"),players)=="已回收","sink may be sold when washer exists")
	check(sale(s,find(s,"washer"),players)=="保留至少一件洗盘设备","last washing route protected")
	check(Map.accessible(s.stations,players),"surviving kitchen accessible")
	# Remove three of four valid chairs; an unrelated chair elsewhere must
	# not allow selling the last chair actually assigned to a table.
	for step in 3:
		var seats:=Layout.seats(s.stations)
		var chair_cell:Vector2i=seats.values()[0]
		var id:int=Map.occupied(s.stations)[chair_cell]
		check(sale(s,id,players)=="已回收","sell spare seating")
	check(Layout.seats(s.stations).size()==1,"one usable seat remains")
	var spare := Layout.machine("chair",Vector2i(-6,-2),0)
	var placed := false
	for x in range(-6,7):
		for z in range(-3,0):
			spare.cell=Vector2i(x,z)
			if Map.fits(s.stations,spare) and not players.has(spare.cell) and Map.accessible(s.stations+[spare],players) and Layout.seats(s.stations+[spare]).size()==1:
				s.stations.append(spare)
				placed=true
				break
		if placed:break
	check(placed,"unpaired spare chair fixture")
	var last_table: int=Layout.seats(s.stations).keys()[0]
	var last_chair: int=Map.occupied(s.stations)[Layout.seats(s.stations)[last_table]]
	check(sale(s,last_chair,players)=="保留至少一个可用座位","unrelated chair cannot bypass seating safeguard")
	check(sale(s,last_table,players)=="保留至少一个可用座位","unrelated tables cannot bypass seating safeguard")
	check(sale(s,s.stations.find(spare),players)=="已回收","unpaired chair can be sold")
	check(r.buy("research",players)=="已购买","research desk")
	cash=s.money
	cost=s.cost
	check(E.manage(s,"discount","",-1,players)=="研究完成" and s.discount==1,"global discount does not require a target")
	check(s.money==cash-15 and s.cost==cost+15,"discount charged once")
	check(r.buy("grab",players)=="已购买","grab purchase")
	var index:=find(s,"grab")
	check(r.arrange(0,index,s.stations[index].cell,true,players)=="已旋转","rotate actual machine")
	check(E.manage(s,"upgrade","",index,players)=="研究完成","upgrade")
	for i in Rules.Menu.filter_choices(s).size():
		E.manage(s,"filter","",index,players)
		if s.stations[index].filter=="lettuce":break
	var original:Dictionary=s.stations[index]
	check(original.level==2 and original.rot==1 and original.filter=="lettuce","real source configuration")
	cash=s.money
	cost=s.cost
	var rev:int=s.revision
	var copy_cost:=E.copy_price(s,original)
	check(E.manage(s,"copy","",index,players)=="研究完成","copy through actual research")
	var copy:Dictionary=s.stations[-1]
	check(copy.kind==original.kind and copy.level==original.level and copy.rot==original.rot and copy.filter==original.filter,"copy retains rotation, upgrade and filter")
	check(copy.cell!=original.cell and copy.item=="" and copy.guest==-1 and copy.time==0,"copy fresh state and new cell")
	check(s.money==cash-copy_cost and s.cost==cost+copy_cost and s.revision==rev+1,"one charge and one revision")
	var refund:=floori(E.price(s,copy.kind)*.5)
	check(sale(s,s.stations.size()-1,players)=="已回收","sell copied fixture")
	check(s.money==cash-copy_cost+refund and s.cost==cost+copy_cost-refund and copy_cost>refund,"no profitable copy-resell exploit; net expenditure recorded")
	# Insufficient funds may not change configuration, placement, or ledger.
	var funds:int=s.money
	s.money=0
	var snapshot=s.stations.duplicate(true)
	cost=s.cost
	check(E.manage(s,"copy","",index,players).begins_with("复制需要") and s.stations==snapshot and s.cost==cost,"atomic rejection")
	s.money=funds
	# All these real purchases/sales leave a path, a seat and the recipe
	# machinery; start the actual dining day rather than only checking price.
	check(r.advance(players)=="开始营业","modified restaurant opens")
	# A prep-only operation cannot alter state during service.
	check(E.manage(s,"copy","",index,players)=="" and s.stations==snapshot,"cannot duplicate during service")
	# Exercise the real market rebuild after an action; failure and success
	# must stay visible rather than being replaced by the default help.
	var game=Game.instantiate()
	root.add_child(game)
	game.begin(2,{"mode":"practice","family":2})
	game.set_physics_process(false)
	TranslationServer.set_locale("en")
	game.command("shop")
	await process_frame
	game.rules.s.money=0
	game.command("buy","counter")
	check(game.ui.market_status.text==game.ui.tr("金币不足"),"market retains failed purchase message")
	game.rules.s.money=1000
	game.command("buy","research")
	check(game.ui.market_status.text==game.ui.tr("已购买"),"market retains successful purchase message")
	game.ui.market_scroll.scroll_vertical=100
	await process_frame
	var prev:int=game.ui.market_scroll.scroll_vertical
	game.command("discount")
	await process_frame
	await process_frame
	check(game.ui.market_status.text==game.ui.tr("研究完成") and game.rules.s.discount==1,"real market discount no target")
	check(game.ui.market_scroll.scroll_vertical==prev,"market retains scroll on unchanged offers")
	if "--render" in OS.get_cmdline_user_args():
		TranslationServer.set_locale("zh_CN")
		game.ui.market(game.rules.s)
		game.command("refresh")
		await create_timer(.55).timeout
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("/tmp/restaurant_market_17.png")
	# Real career market: the normal 11/12 offers fit a two-column
	# landscape panel without scrolling. Exercise both localizations.
	game.command("back")
	game.begin(2,{"mode":"career","family":2,"variant":"seeded","seed":42})
	game.set_physics_process(false)
	for locale in ["zh_CN","en"]:
		TranslationServer.set_locale(locale)
		for size in [Vector2i(1280,720),Vector2i(844,390)]:
			root.size=size
			game.command("shop")
			await process_frame
			await process_frame
			var grid:GridContainer=game.ui.root.find_child("MarketOffers",true,false)
			var scroll:ScrollContainer=game.ui.market_scroll
			check(grid.columns==2 and grid.get_child_count()==game.rules.s.offers.size(),"two-column canonical offer list")
			var visible_rect:=scroll.get_global_rect().grow(1)
			for line in grid.get_children():
				var purchase:Button=line.get_node("Purchase")
				var reserve:Button=line.get_node("Reserve")
				check(visible_rect.encloses(line.get_global_rect()),"all career offers in view: "+str(line.name))
				check(purchase.size.y>=58 and reserve.size.y>=58 and not purchase.get_global_rect().intersects(reserve.get_global_rect()),"larger separate touch targets")
			for panel in game.ui.root.get_children():
				if panel is PanelContainer:check(game.ui.root.get_rect().grow(1).encloses(panel.get_rect()),"market within landscape screen")
			game.command("back")
	game.command("shop")
	await process_frame
	var old_money:int=game.rules.s.money
	var offer:Control=game.ui.root.find_child("Offer_counter",true,false)
	offer.get_node("Reserve").pressed.emit()
	await process_frame
	await process_frame
	check(game.rules.s.hold=="counter" and game.ui.market_status.text==game.ui.tr("已更新保留项"),"real reserve action from second layout")
	offer=game.ui.root.find_child("Offer_counter",true,false)
	var actual_price:int=E.price(game.rules.s,"counter")
	offer.get_node("Purchase").pressed.emit()
	await process_frame
	check(game.rules.s.money==old_money-actual_price and game.ui.market_status.text==game.ui.tr("已购买"),"real purchase from rebuilt grid")
	game.command("back")
	# Day-three quick lesson offered five devices, but only four shortcuts
	# were reachable. Exercise the actual HUD and purchase path in both
	# control configurations using an isolated day-three UI fixture.
	for touch in [false,true]:
		game.begin(2,{"mode":"quick","chapter":6})
		game.set_physics_process(false)
		Rules.Day.next_day(game.rules.s,game.rules.kitchen)
		Rules.Day.next_day(game.rules.s,game.rules.kitchen)
		game.ui.touch_enabled=touch
		game.rules.s.money=1000
		game.refresh_screen()
		await process_frame
		await process_frame
		var all_equipment:Button=game.ui.root.find_child("ShopAllOffers",true,false)
		check(all_equipment!=null and game.rules.s.offers.has("washer"),"lesson six day three exposes all equipment")
		all_equipment.pressed.emit()
		await process_frame
		await process_frame
		var washer:Control=game.ui.root.find_child("Offer_washer",true,false)
		check(washer!=null and washer.get_node_or_null("Reserve")==null,"lesson-only shop shows every valid purchase without unsupported operations")
		var washer_count:int=game.rules.s.stations.filter(func(m):return m.kind=="washer").size()
		var old_cash:int=game.rules.s.money
		var washer_price:int=E.price(game.rules.s,"washer")
		washer.get_node("Purchase").pressed.emit()
		await process_frame
		check(game.rules.s.money==old_cash-washer_price and game.rules.s.stations.filter(func(m):return m.kind=="washer").size()==washer_count+1,"lesson six real UI buys washer")
		game.command("back")
	# The new net ledger and seed offer catalogue are not compatible with
	# previous development runs. A version-6 fixture must stay untouched.
	var Store = preload("res://modes/restaurant/game/store.gd")
	var isolated = Store.new("user://economy-version-test/")
	var prior_path: String = isolated.base+"slot_1.save"
	var prior = FileAccess.open(prior_path,FileAccess.WRITE)
	var payload := var_to_bytes({"version":6,"data":game.rules.s})
	prior.store_32(payload.size())
	prior.store_buffer(payload)
	prior.close()
	check(isolated.read("slot_1").is_empty() and FileAccess.file_exists(prior_path),"old record rejected, not deleted")
	check(Store.VERSION==7 and Store.new().base.contains("restaurant_v7/"),"separate new save directory")
	game.queue_free()
	await process_frame
	print("Restaurant economy: %d checks, %d failures"%[checks,errors])
	quit(int(errors>0))
