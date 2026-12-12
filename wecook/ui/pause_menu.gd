extends Control

## Pause overlay. The kitchen stays visible behind a light scrim so the player
## can still read the room. Online menus do not stop the shift, and the text
## says so instead of pretending otherwise.

signal resume_requested
signal restart_requested


func display_online() -> void:
	%Heading.text = "Online menu"
	%Details.text = ("The shift is still running. The clock, the tickets and every "
		+ "cooking timer keep moving while this menu is open.")
	%Secondary.text = "Leave room"
	%Note.text = "Esc closes this menu"


func _resume() -> void:
	resume_requested.emit()


func _restart() -> void:
	restart_requested.emit()
