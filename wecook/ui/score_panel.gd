extends Control

const Widgets := preload("res://ui/hud_widgets.gd")
signal closed
var live: Label
var state_text: Label

func setup(level: String, records, stars: int, best: int) -> void:
	theme = preload("res://assets/ui/moon_dock_theme.tres")
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	Widgets.shade(self)
	var dialog := Widgets.fixed_panel(self,Rect2(370,134,540,452))
	var box := Widgets.column(dialog,12)
	box.position = Vector2(32,24)
	box.size = Vector2(476,404)
	Widgets.label(box, tr("Scores") + " · " + tr(level), 28).theme_type_variation = &"Display"
	live = Widgets.label(box, "", 44)
	live.theme_type_variation = &"Display"
	live.add_theme_color_override("font_color", Color("#197b70"))
	state_text = Widgets.label(box, "", 21)
	for mode in [[tr("Solo"),false,false],[tr("Local"),true,false],[tr("Network duo"),true,true]]:
		var value: int = records.score(mode[1],mode[2]) if records else 0
		var count: int = records.stars(mode[1],mode[2]) if records else 0
		Widgets.label(box, "%s      %s" % [mode[0], "%d   %s" % [value,"★".repeat(count)] if value or count else tr("No record")], 21)
	Widgets.label(box, tr("Campaign best") + "     %s" % ("%d   %s" % [best,"★".repeat(stars)] if best or stars else tr("No record")), 21)
	Widgets.button(box,"Close",closed.emit,Vector2(0,52),&"",-1,null,Control.FOCUS_ALL)

func refresh(state) -> void:
	live.text = tr("Current score") + "   %d" % state.score
	state_text.text = "%s   %d / %d / %d" % ["★".repeat(state.stars()) + "☆".repeat(3-state.stars()), state.rules.star_scores.x,state.rules.star_scores.y,state.rules.star_scores.z]
