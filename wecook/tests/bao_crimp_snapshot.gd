extends SceneTree
const Kitchen:=preload("res://kitchen/world/kitchen.gd")
const S:=Kitchen.State
const I:=S.Item
const Sync:=preload("res://network/kitchen_sync.gd")
var checks:=0
var fails:=0
func _initialize(): call_deferred("_run")
func check(ok:bool,label:String):
	checks+=1
	if not ok: fails+=1;push_error(label)
func _run():
	var room:Kitchen=load("res://levels/level_41/kitchen.tscn").instantiate()
	root.add_child(room);room.start_shift(true);room.set_physics_process(false)
	await physics_frame
	var s:=room.state
	check(s.rules.crimp_required,"level rule preserves crimp")
	s.slots[&"form"].item=I.BAO_WRAPPER;s.hands[1]=I.CUT_PORK
	check(not s.can_use(1,&"form"),"ordinary form cannot bypass pork crease")
	s.hands[1]=I.EMPTY;s.slots[&"crimp"].item=I.RAW_BEEF_CARROT_BAO
	check(s.bao_crimp_press(1,&"crimp",2),"south press")
	var packet:=Sync.new(room).snapshot(3,1)
	var replica:Kitchen=load("res://levels/level_41/kitchen.tscn").instantiate()
	root.add_child(replica);replica.start_shift(true);replica.set_physics_process(false)
	await physics_frame
	var copy:=Sync.new(replica)
	check(copy.apply(packet,3,0)==1,"partial press snapshot accepted")
	check(replica.state.slots[&"crimp"].timer==2 and replica.state.slots[&"crimp"].item==I.RAW_BEEF_CARROT_BAO,"partial state preserved")
	check(s.bao_crimp_press(2,&"crimp",1),"north press")
	packet=Sync.new(room).snapshot(3,2)
	check(copy.apply(packet,3,1)==2 and replica.state.slots[&"crimp"].timer==3,"completed press replicated")
	check(packet.size()<=1200 and packet.decompress_dynamic(4096,FileAccess.COMPRESSION_DEFLATE).size()>0,"bounded snapshot")
	print("CRIMP_PACKET ",packet.size()," / ",packet.decompress_dynamic(4096,FileAccess.COMPRESSION_DEFLATE).size()," bytes")
	print("CRIMP_SNAPSHOT ",checks," checks ",fails," failures")
	quit(int(fails>0))
