extends Control

var local_only := false
var room_only := false

func configure(audio, online: bool, guest: bool, personal: bool) -> void:
	local_only = personal
	room_only = online and not personal
	var dialog := $Dialog
	dialog.get_node("Heading").text = "Room paused" if room_only else ("Personal settings" if personal else "Shift paused")
	dialog.get_node("Primary").text = "Close" if personal else "Resume"
	dialog.get_node("Primary").visible = not room_only or not guest
	dialog.get_node("Map").visible = not guest and not personal
	dialog.get_node("Secondary").visible = not guest and not personal
	dialog.get_node("Room").visible = online and not guest and personal
	dialog.get_node("Personal").visible = room_only
	dialog.get_node("Volume").visible = not room_only
	dialog.get_node("Caption").visible = not room_only
	dialog.get_node("Mute").visible = not room_only
	dialog.get_node("View").visible = not room_only
	dialog.get_node("ViewLabel").visible = not room_only
	dialog.get_node("Leave").visible = true
	var sync := func():
		$Dialog/Volume.set_value_no_signal(audio.volume * 100)
		$Dialog/Mute.set_pressed_no_signal(audio.muted)
	sync.call()
	audio.settings_changed.connect(sync)
	$Dialog/Volume.value_changed.connect(func(value): audio.adjust(value / 100.0))
	$Dialog/Mute.toggled.connect(func(enabled):
		audio.muted = enabled
		audio.adjust(audio.volume)
	)
	if room_only:
		$Dialog/Personal.position = Vector2(20, 72)
		$Dialog/Primary.position = Vector2(218, 72)
		$Dialog/Secondary.position = Vector2(20, 138)
		$Dialog/Map.position = Vector2(218, 138)
		$Dialog/Leave.position = Vector2(20, 204)
		$Dialog/Leave.size.x = 384
		dialog.size.y = 278
	elif personal:
		$Dialog/Primary.position = Vector2(20, 238)
		$Dialog/Room.position = Vector2(218, 238)
		$Dialog/Leave.position = Vector2(20, 304)
		$Dialog/Leave.size.x = 384
		dialog.size.y = 378
	else:
		dialog.size.y = 378

func set_zoom(value: float, callback: Callable) -> void:
	$Dialog/View.value = value
	$Dialog/ViewLabel.text = tr("View") + "    %d%%" % roundi(value / 3.0 * 100)
	$Dialog/View.value_changed.connect(func(v):
		$Dialog/ViewLabel.text = tr("View") + "    %d%%" % roundi(v / 3.0 * 100)
		callback.call(v)
	)
