extends SceneTree
const Game=preload("res://modes/restaurant/game/game.tscn")
const Map=preload("res://modes/restaurant/levels/corner.gd")
const Room=preload("res://modes/restaurant/world/dining_room.gd")
var checks:=0
var failures:=0
func _initialize():run.call_deferred()
func check(ok:bool,why:String):
	checks+=1
	if not ok:failures+=1;push_error(why)

func run():
	var g=Game.instantiate()
	root.add_child(g);g.begin(2,{"mode":"quick","chapter":1});g.set_physics_process(false)
	var s=g.rules.s
	var room=g.room
	var leaf:int=s.stations.find_custom(func(m):return m.kind=="lettuce")
	var chef=room.chefs[0]
	TranslationServer.set_locale("en")
	chef.position=Map.world(Vector2i(-3,-3));chef.face(Vector3.FORWARD)
	room.chefs[1].position=Map.world(Vector2i(1,-2))
	check(room.aim(0,s).id==leaf,"real stock shelf targeted")
	g.local_action(0,"use")
	check(s.moving[0]==leaf,"real arrange action picks up lettuce shelf")
	check(room.placement_state(0,s,Vector2i(-3,-4))==Room.Placement.READY,"original tile route clear")
	check(room.placement_state(0,s,Vector2i(-2,-4))==Room.Placement.BLOCKED,"occupied board tile red")
	chef.position=Map.world(Vector2i(-1,-2))
	check(room.aim(0,s).cell==Vector2i(-1,-3),"actual facing picks blocking tile")
	var count:int=room.placement_evaluations
	room.draw(s,0)
	var preview=room.previews[0]
	check(preview.get_child(0).material_override.albedo_color.is_equal_approx(Room.PLACEMENT_COLORS[Room.Placement.SERVICE_BLOCKED]),"actual renderer shows amber")
	check(g.context(0).hint=="Route blocked · adjust before opening","English HUD describes amber")
	for n in 120:
		room.placement_state(0,s,Vector2i(-1,-3))
		g.context(0)
	check(room.placement_evaluations==count+1,"241 unchanged queries do one BFS")
	check(s.stations[leaf].cell==Vector2i(-3,-4),"preview never mutates actual layout")
	TranslationServer.set_locale("zh_CN")
	check(g.context(0).hint=="通道受阻 · 营业前调整","Chinese HUD describes amber")
	g.local_action(0,"use")
	check(s.stations[leaf].cell==Vector2i(-1,-3) and s.moving[0]==-1,"temporary rearrangement remains allowed")
	check(g.ui.toast.text=="已放置 · 通道受阻","actual placement gives immediate route warning")
	g.ui.update(s,g.contexts())
	check(g.ui.gameplay.get_node("Layout/LessonCoach/Text").text=="通道受阻 · 营业前调整","tutorial does not falsely tell user to open")
	check(not Map.accessible(s.stations,room.player_cells(s)),"actual staged layout blocks a required route")
	check(g.rules.advance(room.player_cells(s))=="请留出通往桌椅、设备和入口的通道" and s.phase=="prep","opening uses same route check")
	# Restore the original shelf using the actual move action, not a
	# different layout or an injected station replacement.
	chef.position=Map.world(Vector2i(-1,-2));chef.face(Vector3.FORWARD)
	check(room.aim(0,s).id==leaf,"placed shelf remains selectable")
	g.local_action(0,"use")
	chef.position=Map.world(Vector2i(-3,-3));chef.face(Vector3.FORWARD)
	room.draw(s,0)
	check(preview.get_child(0).material_override.albedo_color.is_equal_approx(Room.PLACEMENT_COLORS[Room.Placement.READY]),"resolved route becomes green")
	check(g.context(0).hint=="可摆放 · 通道畅通","Chinese green feedback")
	g.local_action(0,"use")
	check(s.stations[leaf].cell==Vector2i(-3,-4) and Map.accessible(s.stations,room.player_cells(s)),"original legal operating layout restored")
	# Relocate/rotate a real shared node using the same move command as the
	# player, then verify its scene instance, footprint and food anchor.
	room.draw(s,0)
	var previous:Node3D=room.stations[leaf].root
	var old_rot:int=s.stations[leaf].rot
	g.local_action(0,"use")
	check(s.moving[0]==leaf,"actual pickup before rotation")
	g.local_action(0,"rotate")
	check(s.moving[0]==leaf and s.stations[leaf].rot==(old_rot+1)%4,"actual carried stock rotates")
	room.draw(s,0)
	var moved=room.stations[leaf]
	check(moved.fixture==moved.root and moved.root!=previous,"rotation builds the real shared fixture, not a copied visual")
	check(moved.root.global_position.is_equal_approx(Map.world(s.stations[leaf].cell)),"real fixture occupies the committed cell")
	check(is_equal_approx(moved.fixture.get_node("Visual").rotation.y,s.stations[leaf].rot*PI/2.0),"actual visual yaw follows the grid")
	check(moved.root.find_children("*","CollisionShape3D",true,false).size()==1,"single-cell stock has one collision only")
	check(moved.item.get_child_count()>0,"stock view remains populated after rotating")
	g.local_action(0,"use")
	check(s.moving[0]==-1,"real placement after rotation")
	check(g.rules.advance(room.player_cells(s))=="开始营业" and s.phase=="open","actual first tutorial opens successfully")
	g.queue_free();await process_frame
	print("Restaurant placement preview: ",checks," checks, ",failures," failures")
	quit(int(failures>0))
