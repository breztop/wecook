extends RefCounted


# Independent of APK type. A test export must never touch release records.
static func testing() -> bool:
	return ProjectSettings.get_setting("application/config/save_mode", "test") != "release"


static func start() -> void:
	if not testing():
		DirAccess.make_dir_recursive_absolute("user://release")
		return
	var legacy := ["campaign.cfg"]
	for i in range(1, preload("res://levels/catalog.gd").NAMES.size()+1):
		legacy.append("level_%02d.cfg" % i)
	for name in legacy:
		for suffix in ["", ".tmp"]:
			var path: String = "user://" + name + suffix
			if FileAccess.file_exists(path) and DirAccess.remove_absolute(path) != OK:
				push_warning("Cannot remove old test record " + path)
