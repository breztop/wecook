extends RefCounted


# Independent of APK type. A test export must never touch release records.
static func testing() -> bool:
	return ProjectSettings.get_setting("application/config/save_mode", "test") != "release"


static func start() -> void:
	# Test progress is in-memory; old records are not read or erased.
	if not testing():
		DirAccess.make_dir_recursive_absolute("user://release")
