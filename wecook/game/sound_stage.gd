extends Node

const CLIPS := {
	&"wind": preload("res://assets/audio/wind.wav"),
	&"boil": preload("res://assets/audio/boil.wav"),
	&"merge": preload("res://assets/audio/merge.wav"),
	&"laugh": preload("res://assets/audio/laugh.wav"),
	&"fall": preload("res://assets/audio/fall.wav"),
	&"respawn": preload("res://assets/audio/respawn.wav"),
	&"dock": preload("res://assets/audio/dock.wav"),
	&"unlock": preload("res://assets/audio/unlock.wav"),

	&"service_bell": preload("res://assets/audio/service_bell.wav"),
	&"alarm": preload("res://assets/audio/alarm.wav"),
	&"burn": preload("res://assets/audio/burn.wav"),
	&"button": preload("res://assets/audio/button.wav"),
	&"catch": preload("res://assets/audio/catch.wav"),
	&"chop": preload("res://assets/audio/chop.wav"),
	&"clean": preload("res://assets/audio/clean.wav"),
	&"combo": preload("res://assets/audio/combo.wav"),
	&"dash": preload("res://assets/audio/dash.wav"),
	&"expired": preload("res://assets/audio/expired.wav"),
	&"harbor": preload("res://assets/audio/harbor.wav"),
	&"hit": preload("res://assets/audio/hit.wav"),
	&"market": preload("res://assets/audio/market.wav"),
	&"pause": preload("res://assets/audio/pause.wav"),
	&"pickup": preload("res://assets/audio/pickup.wav"),
	&"place": preload("res://assets/audio/place.wav"),
	&"ready": preload("res://assets/audio/ready.wav"),
	&"serve": preload("res://assets/audio/serve.wav"),
	&"sizzle": preload("res://assets/audio/sizzle.wav"),
	&"step": preload("res://assets/audio/step.wav"),
	&"throw": preload("res://assets/audio/throw.wav"),
	&"tick": preload("res://assets/audio/tick.wav"),
	&"ticket": preload("res://assets/audio/ticket.wav"),
	&"wash": preload("res://assets/audio/wash.wav"),
	&"win": preload("res://assets/audio/win.wav"),
}
const ACTION := &"Kitchen"
const AMBIENT := &"Environment"
const UI := &"Interface"
const GAINS := {&"step": -18, &"boil": -16, &"sizzle": -18, &"wash": -15, &"chop": -10, &"tick": -11}

var pool: Array[AudioStreamPlayer] = []
var background := AudioStreamPlayer.new()
var volume := 0.8
var muted := false
var active := false
# Fixed-fps tests can exit before the dummy mixing thread releases its voices.
var silent := DisplayServer.get_name() == "headless" or ("Dummy" in OS.get_cmdline_args() and not "--write-movie" in OS.get_cmdline_args())


func _ready() -> void:
	for bus in [ACTION, AMBIENT, UI]:
		if AudioServer.get_bus_index(bus) == -1:
			AudioServer.add_bus()
			AudioServer.set_bus_name(AudioServer.bus_count - 1, bus)
	for i in 12:
		var voice := AudioStreamPlayer.new()
		add_child(voice)
		pool.append(voice)
	add_child(background)
	background.bus = AMBIENT
	background.volume_db = -13
	adjust(volume)


func adjust(value: float) -> void:
	volume = clampf(value, 0, 1)
	for bus in [ACTION, AMBIENT, UI]:
		var index := AudioServer.get_bus_index(bus)
		AudioServer.set_bus_volume_db(index, linear_to_db(maxf(volume, 0.001)))
		AudioServer.set_bus_mute(index, muted or volume == 0)


func _unhandled_key_input(event: InputEvent) -> void:
	if not event.is_pressed() or event.is_echo():
		return
	match event.keycode:
		KEY_M:
			muted = not muted
		KEY_MINUS, KEY_KP_SUBTRACT:
			volume -= 0.1
		KEY_EQUAL, KEY_KP_ADD:
			volume += 0.1
		_:
			return
	adjust(volume)
	play(&"button")


func begin(level: int) -> void:
	end()
	active = true
	if silent:
		return
	var zone := &"market" if level in [1, 2, 3, 9] else (&"wind" if level in [4, 5, 7, 8] else &"harbor")
	var clip := CLIPS[zone].duplicate() as AudioStreamWAV
	clip.loop_mode = AudioStreamWAV.LOOP_FORWARD
	clip.loop_end = roundi(clip.get_length() * clip.mix_rate)
	background.stream = clip
	background.stream_paused = false
	background.play()
	play(&"ticket")


func end() -> void:
	active = false
	background.stop()
	for voice in pool:
		if voice.bus != UI:
			voice.stop()


func pause(value: bool) -> void:
	background.stream_paused = value
	for voice in pool:
		if voice.bus == ACTION:
			voice.stream_paused = value
	play(&"pause")


func play(cue: StringName) -> void:
	if silent:
		return
	var ui := cue in [&"unlock", &"button", &"pause", &"win", &"expired"]
	if not ui and not active:
		return
	var priority := ui or cue in [&"serve", &"alarm", &"combo", &"respawn"]
	for index in range(pool.size() if priority else pool.size() - 3):
		var voice := pool[index]
		if not voice.playing:
			voice.stream_paused = false
			voice.bus = UI if ui else ACTION
			voice.volume_db = GAINS.get(cue, -7)
			voice.pitch_scale = randf_range(0.92, 1.08) if cue in [&"step", &"chop", &"place"] else 1.0
			voice.stream = CLIPS[cue]
			voice.play()
			return
