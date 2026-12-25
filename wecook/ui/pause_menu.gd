extends Control


func configure(audio, online: bool, guest: bool, local_only: bool) -> void:
	$Dialog/View.visible = online
	if not online:
		$Dialog/Mute.size.x = 384
	$Dialog/Map.visible = not guest
	$Dialog/Secondary.visible = not guest
	$Dialog/Primary.visible = not guest or local_only
	if local_only:
		$Dialog/Heading.text = "Menu"
		$Dialog/Primary.text = "Close"
	if guest:
		$Dialog/Leave.position.y = 184
		$Dialog.size.y = 256
		if not local_only:
			$Dialog/Leave.position.x = 20
			$Dialog/Leave.size.x = 384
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
