extends SceneTree
## Closes the game while the forest is still loading. It must end cleanly, without a hang or crash.
func _init() -> void: _run.call_deferred()
func _run() -> void:
	var g := Game.new()
	root.add_child(g)
	g.headless_setup(7)
	for i in 6:
		g.player.pos += Vector3(260, 0, 0)   # everything around you must load anew
		g.world.focus(g.player.pos)
	print("closing with %d squares loading" % g.world._busy.size())
	quit()
