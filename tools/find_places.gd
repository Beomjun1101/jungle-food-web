extends SceneTree
## Lists spots worth a picture: stream banks, clearings, deep forest. -- <seed>
func _init() -> void:
	var a := OS.get_cmdline_user_args()
	var l := Land.new(int(a[0]) if a.size() > 0 else 7)
	var found := {"stream": 0, "clearing": 0, "forest": 0}
	for r in range(0, 400, 4): for k in 24:
		var p := Vector2.from_angle(k * TAU / 24) * r
		var h := l.height(p.x, p.y)
		var kind := ""
		if h > 0.35 and h < 1.0:
			for q in 16:
				var d := Vector2.from_angle(q * TAU / 16)
				if l.height(p.x + d.x * 3.5, p.y + d.y * 3.5) < -0.15 and l.height(p.x + d.x * 14, p.y + d.y * 14) < -0.1: kind = "stream yaw=%d" % roundi(rad_to_deg(atan2(-d.x, -d.y)))
		elif l.clearing(p.x, p.y) > 0.9: kind = "clearing"
		elif h > 1.5 and l.clearing(p.x, p.y) == 0.0: kind = "forest"
		if kind != "" and found[kind.get_slice(" ", 0)] < 4:
			found[kind.get_slice(" ", 0)] += 1
			print("%s x=%.0f z=%.0f h=%.1f" % [kind, p.x, p.y, h])
	quit()
