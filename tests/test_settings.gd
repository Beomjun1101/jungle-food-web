extends RefCounted
func run(t) -> void:
	var path := "user://test_settings.cfg"
	var s := Settings.new(path)
	s.quality = 2; s.mouse = 1.7; s.volume = 0.3; s.fog = false; s.calm = true; s.dot = true
	s.journal = {"panthera_onca": {"eaten": 0}, "leopardus_pardalis": {"eaten": 3}}
	s.save()
	var r := Settings.new(path)
	t.check(r.quality == 2 and is_equal_approx(r.mouse, 1.7) and is_equal_approx(r.volume, 0.3) and not r.fog and r.calm and r.dot, "settings are remembered")
	t.check(r.journal.size() == 2 and r.journal.leopardus_pardalis.eaten == 3, "the field guide is remembered")
	for bad: String in ["", "}{ not a settings file \u0001", "[play]\nquality=\"lots\"\nmouse=-900\nvolume=nan\nfog=[]\njournal=7\n", "[play]\nquality=99\nmouse=1e30\njournal={1: 2, \"x\": \"y\"}\n"]:
		var f := FileAccess.open(path, FileAccess.WRITE)
		SaveFile.remove(path + ".old")
		f.store_string(bad)
		f.close()
		var b := Settings.new(path)
		t.check(b.quality in [0, 1, 2] and b.mouse >= 0.2 and b.mouse <= 3.0 and b.volume >= 0.0 and b.volume <= 1.0 and b.journal.is_empty(), "a damaged settings file is harmless: " + bad.left(12))
	SaveFile.remove(path)
