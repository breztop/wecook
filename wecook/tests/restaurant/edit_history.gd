extends SceneTree
const Game=preload("res://modes/restaurant/game/game.tscn")
const Map=preload("res://modes/restaurant/levels/corner.gd")
var checks:=0
var failures:=0
func _initialize():run.call_deferred()
func check(ok:bool,why:String):
	checks+=1
	if not ok:failures+=1;push_error(why)
func run():
	root.size=Vector2i(844,390)
	var g=Game.instantiate();root.add_child(g);g.ui.touch_enabled=true
	g.begin(1,{"mode":"career","family":2,"seed":2});g.set_physics_process(false)
	await process_frame
	await process_frame
	var pad=g.controls.touch
	var shop_rect:Rect2=g.ui._hud_shop.get_global_rect()
	var stick_rect:Rect2=pad.stick.get_global_rect()
	var edit_rect:Rect2=g.ui._edit_controls.get_global_rect()
	check(not edit_rect.intersects(stick_rect),"career edit controls clear the joystick zone")
	check(not edit_rect.intersects(shop_rect),"career edit controls clear the shop")
	check(not shop_rect.intersects(stick_rect),"career shop remains clear of joystick zone")
	check(g.ui.root.get_global_rect().grow(1).encloses(shop_rect),"career editor panel is onscreen")
	print("EDIT UI shop ",shop_rect," stick ",stick_rect," edits ",edit_rect)
	var r=g.rules; var s=r.s
	var i:int=s.stations.find_custom(func(m):return m.kind=="decor")
	if i<0: i=s.stations.find_custom(func(m):return m.kind=="counter")
	check(i>=0,"editable station")
	var original:Vector2i=s.stations[i].cell
	var cells:Array=g.room.occupied_by_chefs(s)
	var target:=original
	for x in range(Map.BOUNDS.position.x,Map.BOUNDS.end.x):
		for y in range(Map.BOUNDS.position.y,Map.BOUNDS.end.y):
			var cell:=Vector2i(x,y)
			if cell!=original and not Map.occupied(s.stations).has(cell) and Map.placement(s.stations,Map.proposal(s.stations[i],cell,false),i,cells)==Map.Core.Placement.CLEAR:
				target=cell;break
		if target!=original:break
	check(target!=original,"valid destination")
	var money:int=s.money
	r.arrange(0,i,original,false,cells)
	check(s.moving[0]==i,"shared selection")
	check(g.room.placement_state(0,s,target)>0,"shared preview recognizes valid placement")
	r.arrange(0,-1,target,false,cells)
	check(s.stations[i].cell==target and s.moving[0]<0,"shared commit releases furniture")
	check(r.restore_edit(false,[original])=="没有可恢复的布置" and s.stations[i].cell==target,"undo cannot overlap chef")
	check(r.restore_edit(false,cells)=="已撤销布置" and s.stations[i].cell==original,"shared undo restores position")
	check(r.restore_edit(true,cells)=="已重做布置" and s.stations[i].cell==target,"shared redo restores position")
	check(s.money==money,"layout history cannot change money")
	s.revision+=1
	check(r.restore_edit(false,cells)=="没有可恢复的布置","business revision invalidates history")
	g.queue_free();await process_frame
	print("Restaurant shared edit history: ",checks," checks ",failures," failures")
	quit(int(failures>0))
