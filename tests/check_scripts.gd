extends SceneTree
## Loads every script, so a typing mistake is found in a second.
func _init() -> void:
	var bad := 0
	for dir in ["sim", "world", "ui", "actors", "tools", "tests", ""]:
		for f in DirAccess.get_files_at("res://" + dir):
			if f.ends_with(".gd"):
				var s: GDScript = load("res://" + dir.path_join(f))
				if s == null or not s.can_instantiate(): bad += 1; print("BROKEN ", dir, "/", f)
	print("scripts broken: ", bad)
	quit(bad)
