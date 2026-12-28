class_name Soundscape
extends Node3D
## What you hear is what is there: calls come from real animals near you, at the place they sit.
## Small animals sound higher than big ones, and no call is played twice the same way.

const VOICES := {"macaw": "macaw", "toucan": "toucan", "antbird": "antbird", "hummingbird": "hummingbird", "kingfisher": "kingfisher", "owl": "owl", "harpy": "harpy",
	"hoatzin": "hoatzin", "curassow": "curassow", "frog": "frog", "treefrog": "treefrog", "toad": "toad", "howler": "howler", "capuchin": "capuchin", "squirrelmonkey": "squirrelmonkey",
	"jaguar": "jaguar", "puma": "cat", "margay": "cat", "peccary": "peccary", "caiman": "caiman", "blackcaiman": "caiman", "dolphin": "dolphin", "otter": "coati", "coati": "coati",
	"tayra": "coati", "deer": "deer", "tapir": "harpy", "rat": "rat", "opossum": "rat", "bat": "rat", "viper": "hiss", "boa": "hiss", "agouti": "deer"}
const FAR := ["piha", "tinamou", "toucan", "howler", "macaw", "curassow"]
const FAR_NIGHT := ["owl", "treefrog", "toad", "tinamou"]

var game: Game
var _beds: Dictionary = {}
var _sounds: Dictionary = {}
var _pool: Array = []
var _own := AudioStreamPlayer.new()
var _heart := AudioStreamPlayer.new()
var _wait := 2.0
var _far := 4.0
var _stride := 0.0
var _beat := 0.0
var _was_air := false
var _was_wet := false
var _water := 0.0
var _look := 0.0
var _rng := RandomNumberGenerator.new()

func setup(g: Game) -> void:
	game = g
	_rng.randomize()
	for n: String in ["bed_day", "bed_night", "rain", "stream"]:
		var p := AudioStreamPlayer.new()
		var s: AudioStreamOggVorbis = _clip(n)
		s.loop = true
		p.stream = s
		p.volume_db = -60
		add_child(p)
		p.play(_rng.randf() * 10.0)
		_beds[n] = p
	for i in 10:
		var p := AudioStreamPlayer3D.new()
		p.max_distance = 140
		p.attenuation_filter_cutoff_hz = 6000   # leaves swallow high notes
		add_child(p)
		_pool.append(p)
	_own.max_polyphony = 5
	_heart.stream = _clip("heart")
	add_child(_own)
	add_child(_heart)
	g.made_sound.connect(func(n: String) -> void: own(n, -1.0))

func _clip(n: String) -> AudioStream:
	if not _sounds.has(n): _sounds[n] = load("res://assets/sounds/%s.ogg" % n)
	return _sounds[n]

func _bed(n: String, level: float, dt: float) -> void:
	var p: AudioStreamPlayer = _beds[n]
	p.volume_db = move_toward(p.volume_db, linear_to_db(maxf(level, 0.001)), dt * 14.0)

func voice(n: String, at: Vector3, pitch := 1.0, db := 0.0, reach := 9.0) -> void:
	for p: AudioStreamPlayer3D in _pool:
		if p.playing: continue
		p.stream = _clip(n)
		p.position = at
		p.pitch_scale = clampf(pitch * _rng.randf_range(0.93, 1.07), 0.4, 2.5)
		p.volume_db = db + _rng.randf_range(-3.0, 1.0)
		p.unit_size = reach
		p.play()
		return

func own(n: String, db := -6.0, pitch := 1.0) -> void:
	_own.stream = _clip(n)
	_own.volume_db = db
	_own.pitch_scale = pitch * _rng.randf_range(0.92, 1.08)
	_own.play()

func step(dt: float) -> void:
	var p := game.player
	var dark := game.cycle.darkness()
	_look -= dt
	if _look <= 0.0:
		_look = 0.7
		_water = 0.0
		for r: float in [3.0, 8.0, 15.0]: for k in 6:
			if game.world.ground(p.pos + Vector3(cos(k * 1.047), 0, sin(k * 1.047)) * r) < -0.1: _water = maxf(_water, 1.0 - r / 19.0)
	# animals fall silent when a hunter is running through
	var hush := (0.45 if p.vel.length() > 5.0 else 1.0) * (0.25 if p.is_fish() else 1.0)   # water shuts the forest out
	var soft := minf(0.0, linear_to_db(clampf(p.body.length, 0.04, 1.0))) * 0.8          # small feet make small sounds
	_bed("bed_day", (1.0 - dark) * 0.55 * hush, dt)
	_bed("bed_night", dark * 0.6 * hush, dt)
	_bed("rain", clampf((game.forest.weather.rain - 0.55) * 1.6, 0.0, 0.7), dt)
	_bed("stream", _water * 0.4, dt)
	_wait -= dt
	if _wait <= 0.0:
		_wait = _rng.randf_range(1.2, 6.0)
		var able := game.wildlife.actors.filter(func(n: Wildlife.Actor) -> bool: return VOICES.has(n.a.species) and n.brain.state in [AnimalBrain.CALM, AnimalBrain.ALERT])
		if not able.is_empty():
			var n: Wildlife.Actor = able[_rng.randi() % able.size()]
			voice(VOICES[n.a.species], n.pos, clampf(pow(float(game.web.species[n.a.species].mass_kg) / n.kind.kg, 0.22), 0.6, 1.7), -4.0)
	_far -= dt
	if _far <= 0.0:
		_far = _rng.randf_range(6.0, 24.0)
		var list: Array = FAR_NIGHT if dark > 0.5 else FAR
		var a := _rng.randf() * TAU
		voice(list[_rng.randi() % list.size()], p.pos + Vector3(cos(a), 0.15, sin(a)) * _rng.randf_range(55.0, 110.0), 1.0, 2.0, 14.0)
	# your own feet: quiet when you stalk
	var v := Vector2(p.vel.x, p.vel.z).length()
	var up := p._leap >= 0.0
	if up and not _was_air: own("splash" if p.is_fish() else "leap", -14.0 + soft)
	if _was_air and not up: own("land", -9.0 + soft)
	_was_air = up
	if p.swimming and not p.is_fish() and not _was_wet: own("splash", -8.0)
	_was_wet = p.swimming
	if not up:
		_stride += v * dt
		if _stride > (0.42 if v < 3.0 else 1.5) * clampf(p.body.length, 0.08, 1.5) and not p.is_fish():
			_stride = 0.0
			if p.swimming: own("splash", -24.0 + soft, 1.4)
			else: own("step%d" % _rng.randi_range(0, 4), lerpf(-34.0, -13.0, clampf(v / 7.0, 0.0, 1.0)) - p.crouched * 5.0 + soft)
	# your heart, when it matters
	var need := maxf(1.0 - p.stamina.value * 1.7, 0.6 - float(p.animal().health))
	for n: Wildlife.Actor in game.wildlife.actors:
		if n.hunting and n.other is String: need = maxf(need, 0.8)
	_beat -= dt
	if need > 0.1 and _beat <= 0.0 and game.alive:
		_beat = lerpf(1.0, 0.45, clampf(need, 0.0, 1.0))
		_heart.volume_db = lerpf(-22.0, -5.0, clampf(need, 0.0, 1.0))
		_heart.play()
