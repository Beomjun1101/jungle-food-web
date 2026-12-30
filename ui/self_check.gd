extends Node
## Plays the finished game for a moment and writes down what happened: proof that a build runs on this computer.
## <game> -- --self-check=<folder> puts pictures and report.txt there. It uses its own save and settings.

var m: Main
var folder: String
var lines: PackedStringArray = []
var _over := false

func _init(main: Main, where: String) -> void:
	m = main
	folder = where
	DirAccess.make_dir_recursive_absolute(folder)
	SaveFile.remove("user://self_check.sav")
	SaveFile.remove("user://self_check.cfg")
	m.life_path = "user://self_check.sav"
	m.settings = Settings.new("user://self_check.cfg")

func _ready() -> void:
	get_tree().create_timer(600.0).timeout.connect(func() -> void: _end("ran out of time in %s" % Main.Mode.keys()[m.mode]))
	_note("%s %s, %s, %s, %s" % [OS.get_name(), OS.get_version(), OS.get_processor_name(), RenderingServer.get_current_rendering_driver_name(), RenderingServer.get_video_adapter_name()])
	await _until(Main.Mode.CHECK)
	_note("the forest has grown")
	m.set_process(false)
	m.skip_check()
	await _picture("1-title")
	await m.be_born()
	m.set_process(false)
	if m.mode != Main.Mode.PLAY: return _end("no life begins")
	var p := m.game.player
	_note("born as %s" % m.session.climb.species_id())
	await _picture("2-born")
	var from := p.pos
	# A millimetre-long mite needs a sprint to cover the same five
	# centimetres within the eight seconds available to this check.
	var tiny := m.game.using_field_body and m.field_body._stride() < 0.015
	for i in 240:
		p.yaw += 0.003 if tiny else 0.01
		if m.game.using_field_body:
			if i % 60 == 0: m.field_body.attack()
			m._advance_field(1.0 / 30.0, Vector2.DOWN, 0.0, tiny)
		else:
			if i % 60 == 0: p.attack()
			p.input = {"forward": 1.0}
			m.advance(1.0 / 30.0)
		if i % 40 == 0: await get_tree().process_frame
	_note("moved %.3f m" % p.pos.distance_to(from))
	await _picture("3-played")
	m._save()
	if not FileAccess.file_exists("user://self_check.sav"): return _end("nothing was saved")
	_note("the life is saved")
	if p.pos.distance_to(from) < 0.05: return _end("the animal does not move")
	_end("")

func _until(mode: int) -> void:
	while m.mode != mode: await get_tree().process_frame

func _picture(what: String) -> void:
	for i in 4: await get_tree().process_frame
	if DisplayServer.get_name() == "headless": return
	await RenderingServer.frame_post_draw
	var pic := get_viewport().get_texture().get_image()
	pic.save_png(folder.path_join(what + ".png"))
	var small: Image = pic.duplicate()
	small.convert(Image.FORMAT_RGB8)
	small.resize(16, 9, Image.INTERPOLATE_LANCZOS)
	var tones := {}
	for y in 9: for x in 16: tones[small.get_pixel(x, y).to_html()] = true
	_note("%s: %d x %d, %d tones" % [what, pic.get_width(), pic.get_height(), tones.size()])
	if tones.size() < 20: _end("the picture %s is empty" % what)

func _note(t: String) -> void:
	lines.append(t)
	print("SELF-CHECK ", t)
	var f := FileAccess.open(folder.path_join("report.txt"), FileAccess.WRITE)
	if f != null: f.store_string("\n".join(lines) + "\n")

## The first verdict stands: the game goes on for a moment after it asked to quit.
func _end(trouble: String) -> void:
	if _over: return
	_over = true
	_note("GOOD" if trouble == "" else "BAD: " + trouble)
	_leave(0 if trouble == "" else 1)

func _leave(code: int) -> void: get_tree().quit(code)
