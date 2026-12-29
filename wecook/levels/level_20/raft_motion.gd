extends "res://levels/shared/shift_motion.gd"

const Raft:=preload("res://levels/level_20/raft_deck.gd")
var dwell:=PackedFloat32Array([0,0,0,0])
@onready var raft:Raft=$Raft

func _dress() -> void:
	pass

func reset(duo:bool) -> void:
	dwell.fill(0)
	super.reset(duo)

func carry(cook:CharacterBody3D,before:Vector3,delta:float,_can_fall:=false)->bool:
	# The player may move anywhere on the bamboo deck, never onto a fixed
	# station foundation. Clamp edge walking; loose food can still sink.
	return super.carry(cook,before,delta,false)

func advance(food:Pass, seconds:float, free:Callable, replica:=false)->void:
	if replica:
		# Existing replicated clock predicts the last authoritative velocity.
		super.advance(food,seconds,free,true)
		return
	var dt:=maxf(0,seconds-clock)
	# Actor carry already used the previous tick velocity. Integrate that
	# exact displacement before deciding the next pressure state.
	var previous:=raft.velocity()
	var at:=raft.clamped(raft.anchor()+previous*dt)
	raft.set_pose(at,previous)
	super.advance(food,seconds,free,false)
	var occupied:=[false,false,false,false]
	for actor in room.actor_ids:
		if room.fallen(actor):continue
		var p:Vector3=room.cooks[actor].position-raft.position
		for i in 4:
			var d:Vector2=(Vector2(p.x,p.z)-Raft.PAD_CENTERS[i]).abs()
			if d.x<=Raft.PAD_HALF and d.y<=Raft.PAD_HALF:occupied[i]=true
	var intent:=Vector2.ZERO
	for i in 4:
		dwell[i]=minf(Raft.HOLD,dwell[i]+dt) if occupied[i] else 0.0
		var active:=dwell[i]>=Raft.HOLD-.00001
		room.state.slots[Raft.COMMANDS[i]].working=active
		if active:intent+=Raft.DIRECTIONS[i]
	# Two opposite directions cancel; orthogonal directions normalize.
	var speed:=intent.normalized()*Raft.SPEED if not intent.is_zero_approx() else Vector2.ZERO
	if (at.x<=-Raft.LIMIT+.0001 and speed.x<0) or (at.x>=Raft.LIMIT-.0001 and speed.x>0):speed.x=0
	if (at.y<=-Raft.LIMIT+.0001 and speed.y<0) or (at.y>=Raft.LIMIT-.0001 and speed.y>0):speed.y=0
	raft.set_pose(at,speed)
	raft.seek(seconds)
