extends SceneTree
const Game := preload("res://game/game.gd")
const Party := preload("res://network/party_session.gd")
var reason:=""
var mapped:=0
var failures:=0
func check(ok:bool,label:String)->void:
	if not ok:failures+=1;push_error(label)

func _initialize()->void:
	run.call_deferred()

func run()->void:
	var a:=OS.get_cmdline_user_args()
	var host:=a[0]=="host"
	var expected:=int(a[2])
	var followup:bool="--followup" in a
	var matching:bool="--matching" in a
	check(Party.VERSION==expected,"actual test endpoint protocol")
	var game:=load("res://game/game.tscn").instantiate() as Game
	game.campaign_path="";game.audio.silent=true
	root.add_child(game)
	game.lan.disconnected.connect(func(message):reason=message)
	game.lan.map_entered.connect(func(_data):mapped+=1)
	if not host:await create_timer(.65).timeout
	game._open_lobby("",false,false)
	game.page.set_online(false);game.page.port.text=a[1]
	if host:game.page.host.pressed.emit()
	else:game.page.address.text="127.0.0.1";game.page.join.pressed.emit()
	var deadline:=Time.get_ticks_msec()+10000
	if host:
		# The rejected client never receives roster, map or player schemas.
		await create_timer(3.5 if followup else 5.5).timeout
		check(game.lan.active and game.lan.hosting and game.lan.members.size()==1 and game.lan.guest==0 and mapped==0 and game.lan.players.is_empty(),"old/new mismatch never admitted into room")
		if followup:
			var until:=Time.get_ticks_msec()+10000
			while mapped==0 and Time.get_ticks_msec()<until:await process_frame
			check(mapped==1 and game.lan.active and game.lan.guest!=0 and game.lan.members.size()==2,"same room accepts compatible client after rejecting old client")
			print("VERSION FOLLOWUP host accepted corrected client")
		game._show_home()
	elif matching:
		while mapped==0 and reason.is_empty() and Time.get_ticks_msec()<deadline:await process_frame
		check(mapped==1 and game.lan.active and game.lan.guest!=0 and reason.is_empty(),"matching client accepted after legacy rejection")
		print("VERSION FOLLOWUP guest joined same room")
	else:
		while reason.is_empty() and Time.get_ticks_msec()<deadline:await process_frame
		check(reason=="Incompatible wecook version." and not game.lan.active and game.lan.players.is_empty() and mapped==0,"actual remote incompatible version rejection")
	print("VERSION REJECT ",a[0]," local=",Party.VERSION," reason=",reason," map_events=",mapped," failures=",failures)
	game.queue_free();await process_frame;quit(int(failures>0))
