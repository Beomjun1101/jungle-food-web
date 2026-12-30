extends SceneTree
## Rule tests. Run: godot --headless --path . -s tests/run_tests.gd
var passed := 0
var failed := 0

func check(ok: bool, what: String) -> void:
	if ok: passed += 1
	else:
		failed += 1
		print("FAIL  ", what)

## Deferred: a skeleton only moves inside a running scene.
func _init() -> void: _run.call_deferred()

func _run() -> void:
	var suites := OS.get_cmdline_user_args()
	if suites.is_empty(): suites = ["food_web", "species", "ecosystem", "forest", "rules", "progress", "bodies", "world", "play", "roles", "abilities", "settings", "speed", "browser", "camera", "screens", "trails", "lessons", "placement", "saves", "practice", "session", "growing", "hits", "tongue", "mouth", "drink", "hud", "wild", "sky", "remains", "river", "experiments", "population", "expedition_menu", "expedition", "nests", "burrow", "flight", "motion"]
	for suite in suites:
		var spec := suite.split("/")
		var path := "res://tests/test_%s.gd" % spec[0]
		if not FileAccess.file_exists(path): continue
		var s: GDScript = load(path)
		if s == null or not s.can_instantiate():
			check(false, suite + ": does not load")
			continue
		if spec.size() == 3: s.new().run(self, int(spec[1]), int(spec[2]))
		else: s.new().run(self)
	print("%d passed, %d failed" % [passed, failed])
	PlantLibrary.forget()
	quit(1 if failed > 0 else 0)
