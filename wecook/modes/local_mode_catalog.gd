extends RefCounted
## Local scenes have their own lifecycle and are deliberately not RoomModes.
## The room catalog only discovers mode.gd; these scenes never enter a party.
const SCENES := {
	&"local_duel": "res://modes/local_duel/local_duel.tscn",
	&"local_duel_split": "res://modes/local_duel/local_duel_split.tscn",
	&"challenge": "res://modes/challenge/challenge.tscn",
	&"free_kitchen": "res://modes/free_kitchen/free_kitchen.tscn",
	&"fish_dodge": "res://modes/entertainment/fish_dodge.tscn",
}

static func create(id: StringName) -> Node:
	if not SCENES.has(id):
		return null
	var packed := load(SCENES[id]) as PackedScene
	return packed.instantiate() if packed else null
