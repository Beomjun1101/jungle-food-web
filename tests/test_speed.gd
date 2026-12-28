extends RefCounted
## The speed check before the start screen: it must choose what a computer can really draw.
func run(t) -> void:
	var bar := SpeedCheck.new(0)
	var last := 0.0
	var back := false
	for i in 3000:
		if bar.done: break
		if i == 300: bar.again()
		bar.step(1.0 / 20.0)
		if bar.part() < last: back = true
		last = bar.part()
	t.check(not back and last == 1.0, "the bar only moves forward, and ends full (%.2f)" % last)
	t.check("unavailable" in bar.report("chip", 0, "Web", Vector2i(800, 600)) and "0 GB" not in bar.report("chip", 0, "Web", Vector2i(800, 600)) and "16 GB" in bar.report("chip", 16, "macOS", Vector2i(800, 600)), "unknown memory is called unavailable, never 0 GB")
	t.check(_try([120.0, 120.0, 120.0, 120.0]) == [2, true], "a fast computer gets the High picture")
	t.check(_try([31.0, 59.0, 60.0, 60.0]) == [1, true], "a normal one gets Medium")
	t.check(_try([12.0, 25.0, 55.0, 60.0]) == [0, true], "a slow one gets Low")
	t.check(_try([5.0, 9.0, 20.0, 28.0]) == [0, false], "a very slow one gets Low without mist")
	var s := SpeedCheck.new()
	for i in 20: s.step(0.4)                      # shaders are built in the first moments
	for i in 2000: if not s.done: s.step(1.0 / 60.0)
	t.check(s.quality == 2, "slow first moments do not count against you")
	var h := SpeedCheck.new()                     # smooth on average, but with bad stops
	for i in 4000: if not h.done: h.step(0.09 if i % 12 == 0 and h.quality == 2 else 0.011)
	t.check(h.quality == 1, "a picture that stops and starts is not good enough")
	var r := SpeedCheck.new()
	for i in 200: r.step(1.0 / 60.0)
	r.again()
	t.check(r.quality == 2 and r.lines.is_empty() and not r.done, "a measurement you looked away from starts again")
	t.check(r.part() >= 0.0 and r.part() <= 1.0, "it knows how far it is")
	var text := s.report("Test chip", 8, "macOS 15", Vector2i(1440, 900))
	t.check("Test chip" in text and "8 GB" in text and "High" in text and "60" in text, "the result has what is needed to help you")

## fps for High, Medium, Low, Low without mist
func _try(fps: Array) -> Array:
	var s := SpeedCheck.new()
	for i in 20000:
		if s.done: break
		s.step(1.0 / fps[s.round_])
	return [s.quality, s.mist] if s.done else ["never ends"]
