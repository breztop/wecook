extends Node

const MUSIC := {
	&"bistro": "res://assets/audio/bistro.ogg",
	&"sky": "res://assets/audio/sky.ogg",
	&"river": "res://assets/audio/river.ogg",
	&"mine": "res://assets/audio/mine.ogg",
	&"castle": "res://assets/audio/castle.ogg",
	&"city": "res://assets/audio/city.ogg",
}
const AMBIENCE := {
	&"wind": "res://assets/audio/wind.ogg",
	&"harbor": "res://assets/audio/harbor.ogg",
	&"market": "res://assets/audio/market.ogg",
}
const CLIPS := {
	&"mixer": preload("res://assets/audio/mixer.wav"),
	&"steam": preload("res://assets/audio/steam.wav"),
	&"ceramic": preload("res://assets/audio/ceramic.wav"),
	&"portal": preload("res://assets/audio/portal.wav"),
	&"splash": preload("res://assets/audio/splash.wav"),
	&"conveyor": preload("res://assets/audio/conveyor.wav"),
	&"knife": preload("res://assets/audio/knife.wav"),
	&"oven": preload("res://assets/audio/oven.wav"),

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
	&"hit": preload("res://assets/audio/hit.wav"),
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
const GAINS := {&"knife": -11, &"conveyor": -19, &"steam": -18, &"oven": -17, &"mixer": -17, &"ceramic": -12,
	&"step": -18, &"boil": -16, &"sizzle": -18, &"wash": -15, &"chop": -10, &"tick": -11}

var pool: Array[AudioStreamPlayer] = []
var music := AudioStreamPlayer.new()
var background := AudioStreamPlayer.new()
var volume := 0.8
signal settings_changed
var muted := false
var active := false
# Embedded activities reuse the voice pool without changing global settings.
var effects_only := false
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
	add_child(music)
	music.bus = AMBIENT
	music.volume_db = -6
	add_child(background)
	background.bus = AMBIENT
	background.volume_db = -17
	if effects_only:
		active = true
		set_process_unhandled_key_input(false)
	else:
		adjust(volume)


func adjust(value: float) -> void:
	volume = clampf(value, 0, 1)
	for bus in [ACTION, AMBIENT, UI]:
		var index := AudioServer.get_bus_index(bus)
		AudioServer.set_bus_volume_db(index, linear_to_db(maxf(volume, 0.001)))
		AudioServer.set_bus_mute(index, muted or volume == 0)
	settings_changed.emit()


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
	var theme := &"bistro"
	match level + 1:
		5, 6, 8, 9, 26, 31, 34: theme = &"sky"
		7, 17, 18, 20, 21, 22, 25, 32, 33, 35: theme = &"river"
		10, 11, 24, 27: theme = &"mine"
		13, 14, 15, 16, 28, 29, 30, 36: theme = &"castle"
		19, 23, 38, 41: theme = &"city"
	var song := load(MUSIC[theme]) as AudioStreamOggVorbis
	song.loop = true
	music.stream = song
	music.stream_paused = false
	music.play()
	var zone := &"market"
	if theme in [&"sky", &"castle", &"mine"]:
		zone = &"wind"
	elif theme == &"river":
		zone = &"harbor"
	var clip := load(AMBIENCE[zone]) as AudioStreamOggVorbis
	clip.loop = true
	clip.loop_offset = 0.0
	background.stream = clip
	background.stream_paused = false
	background.play()
	play(&"ticket")


func end() -> void:
	active = false
	music.stop()
	background.stop()
	music.stream = null
	background.stream = null
	for voice in pool:
		if voice.bus != UI:
			voice.stop()


func pause(value: bool) -> void:
	music.stream_paused = value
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
			voice.pitch_scale = randf_range(0.92, 1.08) if cue in [&"step", &"chop", &"place", &"knife", &"wash", &"ceramic", &"sizzle", &"mixer", &"steam"] else 1.0
			voice.stream = CLIPS[cue]
			voice.play()
			return
