class_name Soundscape
extends Node3D
## What you hear is what is there: calls come from real animals near you, at the place they sit.
## Small animals sound higher than big ones, and no call is played twice the same way.

const VOICES := {"macaw": "macaw", "toucan": "toucan", "antbird": "antbird", "hummingbird": "hummingbird", "kingfisher": "kingfisher", "owl": "owl", "harpy": "harpy",
	"hoatzin": "hoatzin", "curassow": "curassow", "frog": "frog", "treefrog": "treefrog", "toad": "toad", "howler": "howler", "capuchin": "capuchin", "squirrelmonkey": "squirrelmonkey",
	"jaguar": "jaguar", "puma": "puma", "margay": "cat", "ocelot": "cat", "peccary": "peccary", "caiman": "caiman", "blackcaiman": "caiman", "dolphin": "dolphin", "otter": "otter", "coati": "coati",
	"tayra": "tayra", "deer": "deer", "tapir": "tapir", "rat": "rat", "opossum": "rat", "bat": "rat", "viper": "hiss", "boa": "hiss", "anaconda": "hiss", "agouti": "deer", "capybara": "capybara"}
## Species whose own voice differs from that of their group. The names are in docs/SOUNDS.md.
const OWN := {"lipaugus_vociferans": "piha", "tinamus_major": "tinamou", "nyctibius_grandis": "potoo", "psophia_crepitans": "trumpeter", "lepidothrix_coronata": "manakin",
	"spizaetus_ornatus": "hawkeagle", "spizaetus_tyrannus": "hawkeagle", "morphnus_guianensis": "hawkeagle", "potos_flavus": "kinkajou", "ateles_chamek": "spidermonkey", "lagothrix_lagothricha": "spidermonkey",
	"anodorhynchus_hyacinthinus": "macaw", "amazona_farinosa": "parrot", "deroptyus_accipitrinus": "parrot", "pionus_menstruus": "parrot", "brotogeris_cyanoptera": "parrot",
	"leptodactylus_pentadactylus": "junglefrog", "allobates_femoralis": "frog2", "allobates_zaparo": "frog2"}
## Far voices, by the hour they are truly heard: [from, to, who].
const FAR := [[4.8, 8.5, ["howler", "macaw", "toucan", "piha", "tinamou", "titi", "curassow", "howler", "trumpeter", "parrot"]], [8.5, 16.0, ["piha", "toucan", "macaw", "piha2", "kingfisher", "hawkeagle", "spidermonkey", "parrot"]],
	[16.0, 19.2, ["tinamou", "macaw", "toucan", "howler", "parrot", "hoatzin"]], [19.2, 28.8, ["owl", "treefrog", "toad", "potoo", "jaguar", "nightjar", "tinamou", "junglefrog", "nightjar"]]]
const FADE_OUT_DB := -60.0
const BEDS := ["bed_day", "bed_night", "bed_dawn", "bed_noon", "bed_frogs", "bed_under", "rain", "stream", "drip", "wind"]

var game: Game
var _beds: Dictionary = {}
var _sounds: Dictionary = {}
var _pool: Array = []
var _own := AudioStreamPlayer.new()
var _heart := AudioStreamPlayer.new()
var _jaws := AudioStreamPlayer.new()     ## chewing and drinking: ends with the mouthful
var heard := ""                 ## the last thing your own mouth did
var _wait := 2.0
var _far := 4.0
var _stride := 0.0
var _beat := 0.0
var _was_air := false
var _was_wet := false
var _water := 0.0
var _look := 0.0
var _storm := AudioStreamPlayer.new()
var _bolts: Array = []          ## thunder on its way: [seconds, metres]
var _rng := RandomNumberGenerator.new()

func setup(g: Game) -> void:
	game = g
	_rng.randomize()
	g.thunder.connect(func(far: float) -> void: _bolts.append([far / 340.0, far]))
	for n: String in BEDS:
		var p := AudioStreamPlayer.new()
		var s: AudioStreamOggVorbis = _clip(n)
		s.loop = true
		p.stream = s
		p.volume_db = FADE_OUT_DB
		_add_listener_sound(p)
		_beds[n] = p
	for i in 14:
		var p := AudioStreamPlayer3D.new()
		p.max_distance = 140
		p.attenuation_filter_cutoff_hz = 6000   # leaves swallow high notes
		add_child(p)
		_pool.append(p)
	_own.max_polyphony = 5
	_heart.stream = _clip("heart")
	_add_listener_sound(_own)
	_add_listener_sound(_heart)
	_add_listener_sound(_storm)
	_add_listener_sound(_jaws)
	g.player.struck.connect(_teeth)
	g.wildlife.happened.connect(func(what: String, d: Dictionary) -> void: if what == "attacked": _bitten(d))
	g.made_sound.connect(_own_sound)
	if OS.has_feature("web"): _prepare_loops()

## The first play of a long recording can stall a frame while the browser receives its PCM.
## Prepare one per frame while the forest loads, including thunder before the first lightning.
func _prepare_loops() -> void:
	for n: String in BEDS + ["thunder_near", "thunder_near2", "thunder_far"]:
		await get_tree().process_frame
		var s := _clip(n)
		if not AudioServer.is_stream_registered_as_sample(s): AudioServer.register_stream_as_sample(s)

## The web export has no mixer thread. Let the browser keep these sounds running through
## long frames. Positional calls stay on the game's mixer for distance and filtering.
func _add_listener_sound(p: AudioStreamPlayer) -> void:
	if OS.has_feature("web"): p.playback_type = AudioServer.PLAYBACK_TYPE_SAMPLE
	add_child(p)

func _own_sound(n: String) -> void:
	match n:
		"tongue": own(n, -10.0)
		"tongue_touch": own(n, -4.0)
		_: own(n, -1.0)

func _clip(n: String) -> AudioStream:
	if not _sounds.has(n): _sounds[n] = load("res://assets/sounds/%s.ogg" % n)
	return _sounds[n]

## One of the recordings of a voice: macaw, macaw2, macaw3 ...
func _take(n: String) -> String:
	if not _takes.has(n):
		_takes[n] = [n]
		for i in range(2, 5): if ResourceLoader.exists("res://assets/sounds/%s%d.ogg" % [n, i]): _takes[n].append("%s%d" % [n, i])
	return _takes[n][_rng.randi() % _takes[n].size()]
var _takes := {}

static func voice_of(a: Dictionary) -> String: return OWN.get(a.get("kind", ""), VOICES.get(a.species, ""))

## The call of one animal, from where it is. A voice recorded from this very species keeps its height;
## one lent by a relative is higher for a smaller animal.
func call_of(n: Wildlife.Actor, db: float, higher := 1.0) -> void:
	var v := voice_of(n.a)
	if v == "": return
	var lent := 1.0 if OWN.has(n.a.get("kind", "")) else clampf(pow(float(game.web.species[n.a.species].mass_kg) / n.kind.kg, 0.15), 0.72, 1.45)
	voice(_take(v), n.pos, higher * lent, db)

func _bed(n: String, level: float, dt: float) -> void:
	var p: AudioStreamPlayer = _beds[n]
	# Keep an audible loop alive through changes in level. Silent layers need no decoder.
	var target := linear_to_db(level) if level > 0.001 else FADE_OUT_DB
	if not p.playing:
		if target <= FADE_OUT_DB: return
		p.play(_rng.randf() * 10.0)
	if p.volume_db != target: p.volume_db = move_toward(p.volume_db, target, dt * 14.0)
	if p.volume_db <= FADE_OUT_DB and target <= FADE_OUT_DB: p.stop()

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

## Teeth on flesh, or on nothing. What you catch cries out, if it has a voice.
func _teeth(what: String, n: Wildlife.Actor) -> void:
	if game.player.role == "frog": return       # its tongue has its own sound
	var small := clampf(1.25 - 0.12 * log(maxf(game.player.animal().get("mass", game.web.species[game.player.role].mass_kg), 0.05)), 0.7, 1.6)
	if what == "miss" or n == null:
		heard = "snap"
		own("bite", -19.0, small * 1.35)
		return
	heard = "bite"
	own("bite", -5.0 if what == "hit" else -2.0, small * (1.0 if what == "hit" else 0.82))
	if n.life != Wildlife.Life.SWIM: call_of(n, -3.0 if what == "hit" else -7.0, 1.2)

func _bitten(d: Dictionary) -> void:
	heard = "bitten"
	own("bite", -1.0, 0.8)
	var n: Wildlife.Actor = d.by
	if n != null: call_of(n, 0.0, 0.9)

## Chewing and lapping last as long as the mouthful does.
func _mouthful() -> void:
	var p := game.player
	var busy := p._feed > 0.0 and p.role != "frog"
	if busy and not _was_fed:
		heard = "drink" if p._sip else "eat"
		_jaws.stream = _clip("stream" if p._sip else "eat")
		_jaws.volume_db = -9.0 if p._sip else -8.0
		_jaws.pitch_scale = _rng.randf_range(1.5, 1.7) if p._sip else clampf(1.3 - 0.10 * log(maxf(game.web.species[p.role].mass_kg, 0.05)), 0.75, 1.5)
		_jaws.play(0.0 if not p._sip else _rng.randf() * 4.0)
	elif not busy and _was_fed: _jaws.stop()
	_was_fed = busy
var _was_fed := false

## How loud the feet of an animal near you are, in dB. Heavy and fast is loud; a stalking cat is not.
static func step_level(n: Wildlife.Actor, p: Player) -> float:
	var d := n.pos.distance_to(p.pos)
	var ears := 30.0 if p.role == "tapeti" else 18.0
	var v := Vector2(n.vel.x, n.vel.z).length()
	if d > ears or v < 0.08 or n.life != Wildlife.Life.GROUND: return -80.0
	return clampf(-27.0 + 3.2 * log(maxf(n.kind.kg, 0.05)) / log(2.718) + 11.0 * minf(v / 4.0, 1.2) + (7.0 if p.role == "tapeti" else 0.0), -46.0, -2.0)

## Feet and leaves around you, each from its own place.
func _feet(dt: float) -> void:
	for n: Wildlife.Actor in game.wildlife.actors:
		if n.life != Wildlife.Life.GROUND: continue
		var v := Vector2(n.vel.x, n.vel.z).length()
		if v < 0.08: continue
		var gone: float = _steps.get(n.id, 0.0) + v * dt
		if gone > (0.5 if v < 3.0 else 1.6) * clampf(n.body.length, 0.15, 1.5):
			gone = 0.0
			var db := step_level(n, game.player)
			if db > -60.0: voice("step%d" % _rng.randi_range(0, 4), n.pos, clampf(1.5 - 0.12 * log(maxf(n.kind.kg, 0.1)), 0.7, 1.8), db, 6.0)
		_steps[n.id] = gone
	if _steps.size() > 300: _steps.clear()
var _steps: Dictionary = {}

## A danger that grows is heard: a low beat, and the voice of the one that comes for you.
func _peril(level: int) -> void:
	if level > _fear and level >= 2 and game.alive:
		var d: Dictionary = game.dangers.around[0]
		heard = "danger"
		own("danger", -13.0 if level == 2 else -6.0)
		if level == 3: for n: Wildlife.Actor in game.wildlife.actors: if n.id == d.id: call_of(n, -2.0, 0.92)
	_fear = level
var _fear := 0

## Wings near you, each beat from its own place, and insects that hum by your ear.
func _wings(dt: float) -> void:
	for n: Wildlife.Actor in game.wildlife.actors:
		if not n.body.flying or n.pos.distance_to(game.player.pos) > 16.0: continue
		var left: float = _beats.get(n.id, 0.0) - dt
		if left <= 0.0:
			var big := clampf(0.5 + 0.18 * log(maxf(n.kind.kg, 0.004) / 0.02), 0.15, 1.6)
			left = 0.16 + 0.17 * big
			voice("flap", n.pos, 1.7 - 0.6 * big, -27.0 + 11.0 * big, 3.0)
		_beats[n.id] = left
	if _beats.size() > 200: _beats.clear()
	_hum -= dt
	if _hum > 0.0: return
	_hum = 0.5
	for b: Dictionary in game.bugs.all:
		if b.group not in ["bees", "flies"] or b.p.distance_to(game.player.camera.position) > 1.6: continue
		_hum = _rng.randf_range(2.0, 6.0)
		voice("buzz", b.p, 1.0 if b.group == "bees" else 1.45, -20.0, 0.5)
		return
var _beats := {}
var _hum := 0.0

## Leaves that brush along your sides when you push through plants.
func _brush(dt: float) -> void:
	var p := game.player
	var v := Vector2(p.vel.x, p.vel.z).length()
	if v < 0.3 or p.swimming or p.cover() < 0.35: return
	_leaves += v * dt
	if _leaves < 0.9 * clampf(p.body.length, 0.1, 1.2): return
	_leaves = _rng.randf_range(-0.3, 0.0)
	voice("rustle", p.pos, clampf(1.5 - 0.35 * p.body.length, 0.8, 1.6), lerpf(-30.0, -15.0, clampf(v / 6.0, 0.0, 1.0)), 2.0)
var _leaves := 0.0

## How loud each layer is, from the hour, the weather, the nearness of water and who listens.
static func mix(hour: float, weather: Dictionary, water: float, fish: bool) -> Dictionary:
	var h := fposmod(hour, 24.0)
	var bell := func(mid: float, wide: float) -> float: return exp(-pow((h - mid) / wide, 2.0))
	var dark := DayCycle.new(h).darkness()
	var rain: float = weather.rain
	var calm := 1.0 - 0.7 * rain                       # few sing in the rain
	var out := {
		"bed_dawn": (0.62 * bell.call(6.3, 0.85) + 0.16 * bell.call(17.6, 0.7)) * calm,
		"bed_day": (1.0 - dark) * 0.42 * calm,
		"bed_noon": (0.50 * bell.call(13.0, 2.4) + 0.30 * bell.call(18.1, 0.6)) * (1.0 - 0.95 * rain),
		"bed_night": dark * 0.55 * calm,
		"bed_frogs": smoothstep(0.1, 0.8, dark) * (0.10 + 0.22 * smoothstep(0.3, 0.9, weather.wet) + 0.28 * water) * (1.0 - 0.25 * rain),
		"wind": 0.55 * smoothstep(0.25, 1.7, Vector2(weather.get("wind", Vector2.ZERO)).length()),
		"rain": 0.85 * pow(rain, 0.8), "stream": water * 0.4, "drip": 0.35 * smoothstep(0.55, 0.95, weather.wet) * (1.0 - rain), "bed_under": 0.0}
	for k: String in out: if out[k] < 0.004: out[k] = 0.0
	if fish:                                            # water shuts the forest out
		for k: String in out: out[k] *= 0.22
		out.bed_under = 0.5
		out.stream = 0.12
	return out

func step(dt: float, field: Variant = null) -> void:
	var p := game.player
	var underground: bool = field != null and field.underground()
	var submerged: bool = (not underground and p.camera.position.y < 0.0) if field != null else p.is_fish()
	var length_m: float = field.body.extent if field != null else p.body.length
	var hour := game.cycle.hour
	_look -= dt
	if _look <= 0.0:
		_look = 0.7
		_water = 0.0
		for r: float in [3.0, 8.0, 15.0]: for k in 6:
			if game.world.ground(p.pos + Vector3(cos(k * 1.047), 0, sin(k * 1.047)) * r) < -0.1: _water = maxf(_water, 1.0 - r / 19.0)
	# animals fall silent when a hunter is running through
	var peril: int = 0 if game.dangers.around.is_empty() else int(game.dangers.around[0].level)
	_peril(peril)
	var hush := (0.45 if p.vel.length() > 5.0 or peril >= 2 else 1.0) * (0.25 if submerged else 1.0)   # water shuts the forest out
	var soft := minf(0.0, linear_to_db(clampf(length_m, 0.04, 1.0))) * 0.8          # small feet make small sounds
	var levels := mix(hour, game.forest.weather, _water, submerged)
	for n: String in levels:
		var gain := 1.0 if n in ["rain", "stream", "drip", "bed_under", "wind"] or submerged else hush
		if underground: gain *= 0.11
		_bed(n, levels[n] * gain, dt)
	for b: Array in _bolts.duplicate():
		b[0] -= dt
		if b[0] > 0.0: continue
		_bolts.erase(b)
		var close: bool = b[1] < 900.0
		_storm.stream = _clip(_take("thunder_near") if close else "thunder_far")
		_storm.volume_db = lerpf(-3.0, -20.0, clampf(b[1] / 3500.0, 0.0, 1.0)) - (12.0 if submerged or underground else 0.0)
		_storm.pitch_scale = _rng.randf_range(0.8, 1.1)
		_storm.play()
	if underground: return
	_wait -= dt
	if _wait <= 0.0:
		_wait = _rng.randf_range(1.2, 6.0) * (0.55 if hour > 5.2 and hour < 8.0 else 1.0) * (1.0 + 1.5 * game.forest.weather.rain)
		var able := game.wildlife.actors.filter(func(n: Wildlife.Actor) -> bool: return voice_of(n.a) != "" and not n.asleep and n.brain.state in [AnimalBrain.CALM, AnimalBrain.ALERT])
		if not able.is_empty():
			var n: Wildlife.Actor = able[_rng.randi() % able.size()]
			call_of(n, -4.0)
	_far -= dt
	if _far <= 0.0:
		_far = _rng.randf_range(6.0, 24.0) * (1.0 + game.forest.weather.rain)
		var list: Array = FAR[3][2]
		for f: Array in FAR: if hour >= f[0] and hour < f[1]: list = f[2]
		var a := _rng.randf() * TAU
		voice(_take(list[_rng.randi() % list.size()]), p.pos + Vector3(cos(a), 0.15, sin(a)) * _rng.randf_range(55.0, 110.0), 1.0, 2.0, 14.0)
	_mouthful()
	if not submerged:
		_feet(dt)
		_wings(dt)
		_brush(dt)
	# your own feet: quiet when you stalk
	var v := Vector2(p.vel.x, p.vel.z).length()
	var up: bool = field.lift > 0.0 if field != null else p._leap >= 0.0
	if up and not _was_air: own("splash" if submerged else "leap", -14.0 + soft)
	if _was_air and not up: own("land", -9.0 + soft)
	_was_air = up
	if p.swimming and not submerged and not _was_wet: own("splash", -8.0)
	_was_wet = p.swimming
	if not up and (field == null or length_m > 0.035):
		_stride += v * dt
		if _stride > (0.42 if v < 3.0 else 1.5) * clampf(length_m, 0.08, 1.5) and not submerged:
			_stride = 0.0
			if p.swimming: own("splash", -24.0 + soft, 1.4)
			else: own("step%d" % _rng.randi_range(0, 4), lerpf(-34.0, -13.0, clampf(v / 7.0, 0.0, 1.0)) - p.crouched * 5.0 + soft)
	# your heart, when it matters
	# The scout has no animal record when playing an insect. Its empty
	# health value must not leave the alarm beating for the entire visit.
	if field != null and field.body.tiny: return
	var health: float = field.run.health if field != null else p.animal().health
	var reserve: float = field.run.energy if field != null else p.stamina.value
	var need := maxf(1.0 - reserve * 1.7, 0.6 - health)
	for n: Wildlife.Actor in game.wildlife.actors:
		if n.hunting and n.other is String: need = maxf(need, 0.8)
	_beat -= dt
	if need > 0.1 and _beat <= 0.0 and game.alive:
		_beat = lerpf(1.0, 0.45, clampf(need, 0.0, 1.0))
		_heart.volume_db = lerpf(-22.0, -5.0, clampf(need, 0.0, 1.0))
		_heart.play()
