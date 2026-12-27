extends Control
## Persistent 3D library: shelves have individual world transforms; the
## camera moves through the room instead of rebuilding a shelf at each page.
signal opened(key:String)
signal transition_finished(index:int)
const ROW := preload("res://cookbook/library_shelf_row.tscn")
const Copy := preload("res://cookbook/recipe_copy.gd")
const SPINE_BOOK := preload("res://cookbook/library_spine_volume.tscn")
const BOOK := preload("res://cookbook/library_book_volume.tscn")
const DISPLAY := preload("res://cookbook/library_shelf_display.tscn")
const ROOM_BAY := preload("res://cookbook/library_room_detail.tscn")
const WOOD := preload("res://cookbook/wood_finish.gdshader")
const SPACING:=15.4
const ENTRY_ANGLE:=-45.0
const ENTRY_DURATION:=1.5
const DISTANT_DETAIL_RANGE:=20.0
var entries:Array=[]
var volumes:Array[Node3D]=[]
var targets:Array[Button]=[]
var origins:Array[Vector3]=[]
var origin_scales:Array[Vector3]=[]
var shelves:Array[Dictionary]=[]
var active_index:=0
var active:=true
var moving:=false
var book_font:Font
var shelf_width:=12.32
var shelf_height:=4.78
var camera_x:=0.0
var camera_yaw:=0.0
var camera_zoom:=1.0
var _camera_tween:Tween
var _hover_tween:Tween
var _hover_index:=-1
var motion_enabled:=true
var _drag_armed:=false
var _dragging:=false
var _drag_start:=Vector2.ZERO
var _drag_camera_x:=0.0
@onready var vp:SubViewport=$WorldView/Viewport
@onready var cam:Camera3D=$WorldView/Viewport/Stage/Camera
@onready var stage:Node3D=$WorldView/Viewport/Stage
@onready var shelf_root:Node3D=$WorldView/Viewport/Stage/Shelves

func _ready() -> void:
	motion_enabled=DisplayServer.get_name()!="headless"
	resized.connect(_on_resize)
	vp.size_changed.connect(_on_resize)

func _clear(node:Node) -> void:
	for child in node.get_children():
		node.remove_child(child)
		child.queue_free()

func configure_library(pages:Array,font:Font) -> void:
	book_font=font
	for i in pages.size():
		shelves.append(_build_shelf(pages[i],i))
	var middle:float=(shelves.size()-1)*SPACING*.5
	var room_width:=float(shelves.size())*SPACING+28.0
	for node in [$WorldView/Viewport/Stage/Floor,$WorldView/Viewport/Stage/Wall,$WorldView/Viewport/Stage/Ceiling,$WorldView/Viewport/Stage/FarWall]:
		node.scale.x=room_width/95.0
	$WorldView/Viewport/Stage/RightWall.position.x=(shelves.size()-1)*SPACING+15.6
	$WorldView/Viewport/Stage/Floor.position.x=middle
	$WorldView/Viewport/Stage/Wall.position.x=middle
	$WorldView/Viewport/Stage/Ceiling.position.x=middle
	$WorldView/Viewport/Stage/FarWall.position.x=middle
	_select_active(0)
	# Start the camera on the angle before the first frame is rendered.
	if motion_enabled:
		moving=true
		_apply_pose(Vector3(0,ENTRY_ANGLE,1.18))
		_update_input()
		call_deferred("_intro")
	else:
		_apply_pose(Vector3.ZERO+Vector3(0,0,1))
		_settle()

func _intro() -> void:
	if not is_inside_tree() or not moving:return
	_tween_pose(Vector3(0,0,1),ENTRY_DURATION,.20)

func _wood(tint:Color) -> ShaderMaterial:
	var m:=ShaderMaterial.new()
	m.shader=WOOD
	m.set_shader_parameter("wood_tint",tint)
	return m

func _box(parent:Node3D,name_:String,pos:Vector3,dimensions:Vector3,mat:Material) -> void:
	var node:=MeshInstance3D.new()
	node.name=name_
	var mesh:=BoxMesh.new()
	mesh.size=dimensions
	mesh.material=mat
	node.mesh=mesh
	node.position=pos
	parent.add_child(node)

func _build_shelf(data:Array,bay_index:int) -> Dictionary:
	var bay:=Node3D.new()
	bay.name="LibraryBay%d"%bay_index
	bay.position.x=bay_index*SPACING
	shelf_root.add_child(bay)
	var room:=ROOM_BAY.instantiate() as Node3D
	bay.add_child(room)
	var furniture:=Node3D.new()
	furniture.name="Furniture"
	bay.add_child(furniture)
	var volume_root:=Node3D.new()
	volume_root.name="Books"
	bay.add_child(volume_root)
	var book_nodes:Array[Node3D]=[]
	var spine_index:bool=not data.is_empty() and data[0].has("count")
	var cols:=ceili(float(data.size())/2.0) if spine_index else 5
	var rows:=2
	var cell:=2.38
	var pitch := 2.13
	var oak := _wood(Color("#593821"))
	var rim := _wood(Color("#87633d"))
	for row in rows:
		var unit := ROW.instantiate() as Node3D
		unit.position = Vector3(0,.35+row*pitch,0)
		unit.scale.x = shelf_width-.34
		furniture.add_child(unit)
		# A grain-finished cap on the board, with moulded edges kept as TSCN.
		_box(furniture,"WoodDeck%d"%row,Vector3(0,.54+row*pitch,.03),Vector3(shelf_width-.40,.078,.96),oak)
	for side in [-1,1]:
		_box(furniture,"Side%d"%side,Vector3(side*(shelf_width*.5-.07),shelf_height*.5,.0),Vector3(.22,shelf_height,1.12),oak)
		_box(furniture,"Trim%d"%side,Vector3(side*(shelf_width*.5-.07),shelf_height*.5,.60),Vector3(.12,shelf_height-.08,.11),rim)
		_box(furniture,"Foot%d"%side,Vector3(side*(shelf_width*.5-.32),.17,.06),Vector3(.55,.34,1.13),oak)
	_box(furniture,"BottomCrown",Vector3(0,.30,.06),Vector3(shelf_width+.15,.21,1.18),rim)
	_box(furniture,"TopCrown",Vector3(0,shelf_height+.02,.06),Vector3(shelf_width+.22,.26,1.23),oak)
	_box(furniture,"TopBead",Vector3(0,shelf_height+.18,.20),Vector3(shelf_width+.40,.075,1.28),rim)
	# In-set vertical dividers and a contrasting back between volumes.
	if not spine_index:
		for col in range(1,cols):
			var x := (col-cols*.5)*cell
			_box(furniture,"Divider%d"%col,Vector3(x,shelf_height*.5,-.27),Vector3(.055,shelf_height-.65,.44),oak)
	var spine_layout:=_spine_layout(data,cols) if spine_index else []
	for index in data.size():
		var entry: Dictionary = data[index]
		var row := index/cols
		var col := index%cols
		var n := (SPINE_BOOK if spine_index else BOOK).instantiate() as Node3D
		volume_root.add_child(n)
		if spine_index:
			n.position=Vector3(spine_layout[index].x,1.43+(rows-1-row)*pitch,.10)
			n.scale.x=spine_layout[index].width/.62
			if spine_layout[index].first:
				var letter:=Label3D.new()
				letter.text=entry.initial
				letter.font=book_font;letter.font_size=33;letter.pixel_size=.0064;letter.modulate=Color("#fff1cb");letter.outline_size=0
				letter.position=Vector3(n.position.x,n.position.y+.98,.50)
				volume_root.add_child(letter)
		else:
			n.position = Vector3((col-(cols-1)*.5)*cell,1.43+(rows-1-row)*pitch,.24)
			n.rotation_degrees = Vector3(-4,(-3.0+col*3.0),-1.2 if (index%2)==0 else 1.1)
		var cover := StandardMaterial3D.new()
		cover.albedo_color = Color(entry.color)
		cover.roughness = .68
		for path in ["FrontCover","BackCover"]:
			n.get_node(path).material_override = cover
		var spine := cover.duplicate() as StandardMaterial3D
		spine.albedo_color = cover.albedo_color if spine_index else cover.albedo_color.darkened(.30)
		n.get_node("Spine").material_override = spine
		var title: Label3D = n.get_node("Title")
		title.font = book_font;title.text = entry.title
		if title.text.length()>6: title.pixel_size *= .80
		var number: Label3D = n.get_node("Number")
		number.font = book_font;number.text = "%02d"% (index+1)
		if spine_index:
			if Copy.chinese():
				title.text="\n".join(entry.title.split(""))
				title.pixel_size=minf(.0061,1.22/(maxi(1,entry.title.length())*52.0*1.13))
			else:
				title.rotation_degrees.z=-90
				title.pixel_size=minf(.0061,1.15/(maxi(1,entry.title.length())*29.0))
			number.text=str(entry.count)
		else:
			var sprite:Sprite3D=n.get_node("Illustration")
			sprite.texture=entry.icon
			if sprite.texture!=null:
				sprite.pixel_size=.92/float(maxi(sprite.texture.get_width(),sprite.texture.get_height()))
		book_nodes.append(n)
	if not spine_index:
		for i in range(data.size(),cols*rows):
			var decor:=DISPLAY.instantiate() as Node3D
			decor.position=Vector3((i%cols-(cols-1)*.5)*cell,.62+(rows-1-i/cols)*pitch,.18)
			furniture.add_child(decor)
	return {"entries":data,"volumes":book_nodes,"root":bay,"detail":true}

# Give each alphabet boundary a larger gap while keeping all book spines
# readable. Each row is laid out from the sorted data, not fixed item IDs.
func _spine_layout(data:Array,cols:int) -> Array:
	var result:Array=[]
	for start in range(0,data.size(),cols):
		var count:=mini(cols,data.size()-start)
		var changes:=0
		for j in range(1,count):
			if data[start+j].initial!=data[start+j-1].initial:changes+=1
		var cell:=minf(.80,(shelf_width-.43)/(float(count)+float(changes)*.36))
		var used:float=cell*(count+changes*.36)
		var left:float=-used*.5
		for j in count:
			var first:bool=j==0 or data[start+j].initial!=data[start+j-1].initial
			if first and j>0:left+=cell*.36
			result.append({"x":left+cell*.5,"width":cell*.86,"first":first})
			left+=cell
	return result

func _select_active(index:int) -> void:
	_reset_hover()
	_clear($TouchTargets)
	targets.clear();origins.clear();origin_scales.clear()
	active_index=index
	entries=shelves[index].entries
	volumes=shelves[index].volumes
	for i in volumes.size():
		origins.append(volumes[i].position)
		origin_scales.append(volumes[i].scale)
		var hit:=Button.new()
		hit.name="BookHit%d"%i
		hit.focus_mode=Control.FOCUS_NONE
		hit.mouse_default_cursor_shape=Control.CURSOR_POINTING_HAND
		hit.tooltip_text=entries[i].title
		for style in ["normal","hover","pressed","focus","disabled"]:
			hit.add_theme_stylebox_override(style,StyleBoxEmpty.new())
		hit.mouse_entered.connect(_hover.bind(i,true))
		hit.mouse_exited.connect(_hover.bind(i,false))
		hit.button_down.connect(_hover.bind(i,true))
		hit.button_up.connect(_hover.bind(i,false))
		hit.pressed.connect(_open.bind(i))
		$TouchTargets.add_child(hit)
		targets.append(hit)

func select_shelf(index:int) -> void:
	if index<0 or index>=shelves.size() or index==active_index:return
	# If the player reverses direction, start from the actual camera pose.
	if _camera_tween!=null and _camera_tween.is_valid():_camera_tween.kill()
	_select_active(index)
	var destination:=Vector3(index*SPACING,0,1)
	if not motion_enabled:
		_apply_pose(destination)
		_settle()
		return
	var duration:=clampf(.78+absf(destination.x-camera_x)/32.0,1.1,2.25)
	_tween_pose(destination,duration)

func _tween_pose(destination:Vector3,duration:float,delay:=0.0) -> void:
	if _camera_tween!=null and _camera_tween.is_valid():_camera_tween.kill()
	moving=true
	_update_input()
	vp.render_target_update_mode=SubViewport.UPDATE_ALWAYS
	_camera_tween=create_tween()
	if delay>0:_camera_tween.tween_interval(delay)
	_camera_tween.tween_method(_apply_pose,Vector3(camera_x,camera_yaw,camera_zoom),destination,duration).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
	_camera_tween.tween_callback(_settle)

func _apply_pose(pose:Vector3) -> void:
	camera_x=pose.x;camera_yaw=pose.y;camera_zoom=pose.z
	if not is_inside_tree() or not is_node_ready() or not cam.is_inside_tree():return
	var aspect:=size.x/maxf(size.y,1.0)
	var fit:=maxf(shelf_height+2.1,shelf_width/maxf(aspect,0.4)+1.3)
	cam.size=fit*camera_zoom
	var center:=Vector3(camera_x,shelf_height*.5+.85,0)
	var yaw:=deg_to_rad(camera_yaw)
	cam.look_at_from_position(center+Vector3(sin(yaw)*13.0,1.0,cos(yaw)*13.0),center)
	cam.make_current()
	_update_detail()

func _update_detail() -> void:
	for i in shelves.size():
		var full:=absf(i*SPACING-camera_x)<DISTANT_DETAIL_RANGE
		if shelves[i].detail==full:continue
		shelves[i].detail=full
		# Distant volumes retain four coarse geometry components. Their text,
		# ornament and artwork are not rendered until the camera gets close.
		for book in shelves[i].volumes:
			for child in book.get_children():
				if child is Node3D and child.name not in ["Pages","FrontCover","BackCover","Spine"]:
					child.visible=full

func _settle() -> void:
	moving=false
	_apply_pose(Vector3(active_index*SPACING,0,1))
	_update_input()
	_layout_targets()
	_request_frame()
	transition_finished.emit(active_index)

func _on_resize() -> void:
	if shelves.is_empty():return
	_apply_pose(Vector3(camera_x,camera_yaw,camera_zoom))
	_layout_targets()
	_request_frame()

func _layout_targets() -> void:
	if moving or not is_inside_tree() or not is_node_ready() or not cam.is_inside_tree() or targets.is_empty() or size.x<1 or size.y<1:return
	for i in targets.size():
		var n:=volumes[i]
		var a:=Vector2(INF,INF)
		var b:=Vector2(-INF,-INF)
		var half_width:=.31 if entries[i].has("count") else .87
		var face_z:=.44 if entries[i].has("count") else .17
		for x in [-half_width,half_width]:
			for y in [-.87,.87]:
				var point:=cam.unproject_position(n.global_transform*Vector3(x,y,face_z))
				a=a.min(point);b=b.max(point)
		var ratio:=size/Vector2(vp.size)
		var margin:=Vector2(1,4) if entries[i].has("count") else Vector2(5,5)
		targets[i].position=a*ratio-margin
		targets[i].size=(b-a)*ratio+margin*2
	_update_input()

func _update_input() -> void:
	$TouchTargets.visible=active and not moving
	for b in targets:b.disabled=not active or moving

func _request_frame() -> void:
	if active and not moving and (_hover_tween==null or not _hover_tween.is_running()):
		vp.render_target_update_mode=SubViewport.UPDATE_ONCE

func _reset_hover() -> void:
	if _hover_tween!=null and _hover_tween.is_valid():_hover_tween.kill()
	if _hover_index>=0 and _hover_index<volumes.size() and _hover_index<origins.size():
		volumes[_hover_index].position=origins[_hover_index]
		volumes[_hover_index].scale=origin_scales[_hover_index]
	_hover_index=-1

func _hover(index:int,enabled:bool) -> void:
	if not active or moving or index>=volumes.size():return
	if _hover_index!=index:
		_reset_hover()
		if not enabled:return
		_hover_index=index
	var n:=volumes[index]
	if _hover_tween!=null and _hover_tween.is_valid():_hover_tween.kill()
	vp.render_target_update_mode=SubViewport.UPDATE_ALWAYS
	_hover_tween=create_tween().set_parallel(true)
	_hover_tween.tween_property(n,"position",origins[index]+Vector3(0,.06,.12) if enabled else origins[index],.14)
	_hover_tween.tween_property(n,"scale",origin_scales[index]*1.035 if enabled else origin_scales[index],.14)
	_hover_tween.finished.connect(_request_frame)

# For larger catalogs, physical neighbouring bays form one continuous
# ingredient aisle. No page controls are exposed. Drag past the threshold
# before suppressing a click; short taps still select individual spines.
func _input(event:InputEvent) -> void:
	if not active or active_index<1 or shelves.size()<=2:return
	if event is InputEventMouseButton and event.button_index==MOUSE_BUTTON_LEFT:
		if event.pressed and not moving and event.position.y>size.y*.25:
			_drag_armed=true;_drag_start=event.position;_drag_camera_x=camera_x
		elif not event.pressed:
			_drag_armed=false
			if _dragging:
				_dragging=false
				var next:int=clampi(roundi(camera_x/SPACING),1,shelves.size()-1)
				_select_active(next)
				_tween_pose(Vector3(next*SPACING,0,1),.35)
				get_viewport().set_input_as_handled()
	elif event is InputEventMouseMotion and _drag_armed:
		var delta:float=event.position.x-_drag_start.x
		if absf(delta)>24.0 and not _dragging:
			_dragging=true;moving=true;_reset_hover();_update_input()
			vp.render_target_update_mode=SubViewport.UPDATE_ALWAYS
		if _dragging:
			var x:=clampf(_drag_camera_x-delta*cam.size/maxf(size.y,1),SPACING,(shelves.size()-1)*SPACING)
			_apply_pose(Vector3(x,0,1))
			get_viewport().set_input_as_handled()

func _open(index:int) -> void:
	if not active or moving or index>=entries.size():return
	opened.emit(entries[index].key)

func set_interactive(value:bool) -> void:
	active=value
	if not value:
		_drag_armed=false;_dragging=false
		_reset_hover()
		if moving:
			if _camera_tween!=null and _camera_tween.is_valid():_camera_tween.kill()
			_settle()
		vp.render_target_update_mode=SubViewport.UPDATE_DISABLED
	else:
		_layout_targets()
		_request_frame()
	_update_input()
