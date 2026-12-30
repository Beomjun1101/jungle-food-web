extends Node
## Finds out what makes a picture slow in this browser. Open the page with #measure at the end
## of its address: the numbers appear in the browser's console. It plays in practice only.

var m: Main
var _n := 0
var _t := {}
var _last := 0

func _init(main: Main) -> void: m = main

func _ready() -> void:
	RenderingServer.viewport_set_measure_render_time(get_viewport().get_viewport_rid(), true)
	m.session.practise("ocelot")
	m._go(Main.Mode.TITLE)
	m._tries = 9
	m._go(Main.Mode.PLAY)
	m.set_process(false)

func _note(what: String, ms: float) -> void: _t.get_or_add(what, []).append(ms)

func _run(what: String, f: Callable) -> void:
	var t := Time.get_ticks_usec()
	f.call()
	_note(what, (Time.get_ticks_usec() - t) / 1000.0)

func _process(_dt: float) -> void:
	var now := Time.get_ticks_usec()
	if _last > 0: _note("picture to picture", (now - _last) / 1000.0)
	_last = now
	var g := m.game
	if not g.alive: g.live_again()
	g.player.input = {"forward": 1.0, "sprint": _n % 200 > 100}
	g.player.yaw += 0.004
	_note("draw, processor", RenderingServer.viewport_get_measured_render_time_cpu(get_viewport().get_viewport_rid()))
	_run("rules and animals", func() -> void: g.step(0.033))
	_run("small animals", func() -> void: m.life.step(0.033))
	_run("close ground", func() -> void: m.close.step(0.033))
	_run("sound", func() -> void: m.sounds.step(0.033))
	_n += 1
	if _n % 25 == 0:
		_run("one save", func() -> void: g.state())
		var out := "MEASURE after %d pictures, quality %d, %d draw calls, %d k triangles, %d MB graphics memory" % [_n, m.settings.quality, RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME),
			RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME) / 1000, RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_VIDEO_MEM_USED) / 1048576]
		for k: String in _t:
			var x: Array = _t[k]
			x.sort()
			out += "\n  %-20s middle %6.1f ms, slowest twentieth %6.1f ms" % [k, x[x.size() / 2], x[int(x.size() * 0.95)]]
		print(out)
		_t = {}
