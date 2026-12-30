extends SceneTree
const Audit:=preload("res://tests/support/fixture_footprint.gd")
const Kitchen:=preload("res://kitchen/world/kitchen.gd")
var checks:=0
var failures:=0
var output_dir:=""
func _initialize()->void:call_deferred("run")
func check(ok:bool,label:String)->void:
	checks+=1
	if not ok:failures+=1;push_error("FIXTURE FAIL: "+label)
func add_shape(parent:Node3D,resource:Shape3D,disabled:=false)->CollisionShape3D:
	var col:=CollisionShape3D.new();col.shape=resource;col.disabled=disabled;parent.add_child(col);return col
func setup_view()->void:
	# Evidence only: floor tiles, light and fixed camera are not colliders
	# and not part of the fixture shape audit.
	var env:=WorldEnvironment.new()
	env.environment=Environment.new()
	env.environment.background_mode=Environment.BG_COLOR
	env.environment.background_color=Color("#233148")
	env.environment.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color=Color.WHITE
	env.environment.ambient_light_energy=.7
	root.add_child(env)
	var sun:=DirectionalLight3D.new();sun.rotation_degrees=Vector3(-50,-35,0);sun.light_energy=1.2;sun.shadow_enabled=true;root.add_child(sun)
	var cam:=Camera3D.new();cam.projection=Camera3D.PROJECTION_ORTHOGONAL;cam.size=5.8;root.add_child(cam)
	cam.position=Vector3(5.0,5.3,3.7);cam.look_at(Vector3(.59,0,-.59));cam.current=true
	for x in range(-2,4):
		for z in range(-4,3):
			var tile:=MeshInstance3D.new();var mesh:=BoxMesh.new();mesh.size=Vector3(1.16,.10,1.16);tile.mesh=mesh
			var mat:=StandardMaterial3D.new();mat.albedo_color=Color("#566d82") if (x+z)%2==0 else Color("#637d91");mat.roughness=.95;tile.material_override=mat
			root.add_child(tile);tile.position=Vector3(.59+x*1.18,-.05,.59+z*1.18)
func snap(name:String)->void:
	if output_dir.is_empty():return
	await process_frame;await RenderingServer.frame_post_draw;await RenderingServer.frame_post_draw
	check(root.get_texture().get_image().save_png(output_dir.path_join(name+".png"))==OK,"actual same-camera fixture "+name)
func run()->void:
	var args:=OS.get_cmdline_user_args()
	if not args.is_empty():
		output_dir=args[0]
		setup_view()

	# Actual instantiated shared station components, a non-level fixture.
	# A nonzero/moving local origin and a 90deg rotation are valid here.
	root.set_meta("kitchen_preview",true)
	var fixture:=Node3D.new();fixture.name="TemporarySharedSinkFixture"
	root.add_child(fixture);fixture.position=Vector3(.59,0,.59);fixture.rotation.y=PI*.5
	var sink=load("res://kitchen/components/sink.tscn").instantiate() as Node3D
	fixture.add_child(sink)
	var drain:=sink.get_node("Drain") as Node3D
	var table=load("res://kitchen/components/counter.tscn").instantiate() as Node3D
	table.name="AdjacentCounter";fixture.add_child(table);table.position=Vector3(2.36,0,0)
	await physics_frame
	var expected:Array[Vector3]=[Vector3.ZERO,Vector3(1.18,0,0),Vector3(2.36,0,0)]
	var nodes:Array[Node3D]=[sink,drain,table]
	var aligned:=Audit.scan(fixture);var overlaps:=Audit.overlaps(aligned.boxes)
	check(aligned.complete and aligned.boxes.size()==3,"all actual sink/drain/table solid boxes covered")
	check(overlaps.solid.is_empty() and overlaps.projected_only.is_empty(),"real three adjacent components do not overlap")
	check(Audit.row_matches(fixture,nodes,expected),"explicit local row matches at rotated offset origin")
	print("FIXTURE aligned supported ",aligned.boxes.size()," area ",aligned.areas.size()," review ",aligned.review.size())
	await snap("aligned")
	# Half-grid displacement perpendicular to the row: not necessarily a
	# physics overlap, but genuine alignment failure. Restore after testing.
	table.position.z+=.59
	check(not Audit.row_matches(fixture,nodes,expected),"negative half-grid anchor caught")
	check(Audit.overlaps(Audit.scan(fixture).boxes).solid.is_empty(),"offset remains distinct; alignment is independent of collision")
	await snap("half_grid_offset")
	table.position=expected[2]
	# Half-grid displacement along the row introduces a true collision.
	table.position.x-=.59
	var shifted:=Audit.scan(fixture);var found:=Audit.overlaps(shifted.boxes)
	check(not Audit.row_matches(fixture,nodes,expected),"negative overlapping row fails alignment")
	check(found.solid.size()==1,"negative real drain/counter overlap flagged")
	print("FIXTURE negative overlapping pair ",found.solid)
	await snap("overlap")
	table.position=expected[2]
	await snap("restored")
	# Area3D/trigger shape may overlap the whole row but is not a player
	# blocking solid. Disabled and nonbox active shapes remain distinct.
	var trigger:=Area3D.new();trigger.name="TestArea";fixture.add_child(trigger);var b:=BoxShape3D.new();b.size=Vector3(5,1,5);add_shape(trigger,b)
	var inactive:=StaticBody3D.new();inactive.name="DisabledSolid";fixture.add_child(inactive);add_shape(inactive,b,true)
	var review_body:=StaticBody3D.new();review_body.name="UnsupportedSolid";fixture.add_child(review_body)
	var sphere:=SphereShape3D.new();sphere.radius=.2;add_shape(review_body,sphere)
	var mixed:=Audit.scan(fixture)
	check(mixed.boxes.size()==3 and mixed.areas.size()==1 and mixed.disabled.size()==1,"triggers and disabled shape excluded from solid boxes")
	check(mixed.review.size()==1 and not mixed.complete,"active nonbox reports review, never passes by omission")
	check(Audit.overlaps(mixed.boxes).solid.is_empty(),"trigger not falsely reported as solid collision")
	print("FIXTURE mixed supported ",mixed.boxes.size()," trigger ",mixed.areas.size()," disabled ",mixed.disabled.size()," review ",mixed.review)
	fixture.free();root.remove_meta("kitchen_preview");await physics_frame
	# Runtime kitchen reparents the drain from sink when wiring the
	# actual shared station pair. Verify that neither active collider is
	# lost and the unchanged authored user-aligned sink row is intact.
	var room:Kitchen=load("res://levels/level_24/kitchen.tscn").instantiate()
	root.add_child(room);room.start_shift(true);room.set_physics_process(false);await physics_frame
	var runtime_sink:Node3D=room.stations[&"sink"];var runtime_drain:Node3D=room.stations[&"drain"]
	check(runtime_sink.get_parent()==runtime_drain.get_parent(),"actual runtime drain reparented independently")
	var sa:=Audit.scan(runtime_sink);var da:=Audit.scan(runtime_drain)
	var combined:Array=sa.boxes+da.boxes
	check(sa.complete and da.complete and combined.size()==2,"actual runtime sink/drain full supported coverage")
	check(Audit.overlaps(combined).solid.is_empty(),"actual runtime wash assembly does not overlap")
	check(absf(runtime_sink.position.z-runtime_drain.position.z)<Audit.EPS and absf(runtime_sink.position.x-runtime_drain.position.x-1.18)<Audit.EPS,"actual left-right wash row remains aligned")
	room.free();await physics_frame
	print("SHARED SINK FOOTPRINT ",checks," checks ",failures," failures (test-only geometry, visual alignment separate)")
	quit(int(failures>0))
