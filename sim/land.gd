class_name Land
extends RefCounted
## The shape of an endless forest. Every point is computed from the world seed, so nothing is
## stored and nothing repeats. Height 0 is the middle height of the water; see Weather.level.

const WATER := 0.0
var seed_value: int
var _hills := FastNoiseLite.new()
var _bumps := FastNoiseLite.new()
var _river := FastNoiseLite.new()
var _creek := FastNoiseLite.new()
var _open := FastNoiseLite.new()
var _low := FastNoiseLite.new()

func _init(world_seed: int) -> void:
	seed_value = world_seed
	var i := 0
	for n: Array in [[_hills, 0.006, 3], [_bumps, 0.11, 2], [_river, 0.0011, 2], [_creek, 0.0042, 2], [_open, 0.011, 2], [_low, 0.0023, 2]]:
		i += 1
		n[0].seed = hash([world_seed, i])
		n[0].noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
		n[0].frequency = n[1]
		n[0].fractal_octaves = n[2]

## 0 in the middle of a river, 1 on dry land.
func _bank(x: float, z: float) -> float:
	var river := absf(_river.get_noise_2d(x, z)) / 0.0011
	var creek := absf(_creek.get_noise_2d(x, z)) / 0.0042
	return minf(smoothstep(5.0, 44.0, river), smoothstep(1.6, 26.0, creek))

func height(x: float, z: float) -> float:
	var low := smoothstep(-0.15, 0.45, _low.get_noise_2d(x, z))  # 1 = flooded forest
	var dry := lerpf(3.4, 0.75, low) + _hills.get_noise_2d(x, z) * lerpf(3.2, 0.5, low)
	dry = maxf(dry, 0.35) + _bumps.get_noise_2d(x, z) * 0.28 + _bumps.get_noise_2d(x * 4.3, z * 4.3) * 0.07
	var b := _bank(x, z)
	var bed := lerpf(-2.2, -0.55, smoothstep(16.0, 44.0, absf(_river.get_noise_2d(x, z)) / 0.0011))
	return lerpf(bed + _bumps.get_noise_2d(z, x) * 0.12, dry, b)

## Where the water goes, and how fast (metres per second). A river is the line where its noise is
## zero, so the current runs along that line: never into a bank, quick in the middle, slow at the edge.
func flow(x: float, z: float) -> Vector2:
	var out := Vector2.ZERO
	for r: Array in [[_river, 0.0011, 32.0, 0.62, 6.0], [_creek, 0.0042, 14.0, 0.45, 2.0]]:
		var n: FastNoiseLite = r[0]
		var near: float = absf(n.get_noise_2d(x, z)) / r[1]
		if near >= r[2]: continue
		var d: float = r[4]
		var up := Vector2(n.get_noise_2d(x + d, z) - n.get_noise_2d(x - d, z), n.get_noise_2d(x, z + d) - n.get_noise_2d(x, z - d))
		if up.length_squared() < 1e-14: continue
		out += Vector2(-up.y, up.x).normalized() * r[3] * (1.0 - smoothstep(r[2] * 0.12, r[2], near))
	return out

func normal(x: float, z: float) -> Vector3:
	var d := 0.4
	return Vector3(height(x - d, z) - height(x + d, z), 2.0 * d, height(x, z - d) - height(x, z + d)).normalized()

## 1 where a fallen giant lets the sun in, 0 under closed canopy.
func clearing(x: float, z: float) -> float:
	return smoothstep(0.34, 0.5, _open.get_noise_2d(x, z)) * smoothstep(0.1, 0.5, height(x, z))

func flooded(x: float, z: float) -> float:
	return smoothstep(-0.15, 0.45, _low.get_noise_2d(x, z)) * smoothstep(-0.2, 0.2, height(x, z))

## Share of each habitat in a square, scaled so that a typical Amazon mix is about 1.
func habitat(corner: Vector2, size: float) -> Dictionary:
	var water := 0.0; var wet := 0.0; var open := 0.0
	var n := 14
	var heights := PackedFloat32Array()
	for i in n: for j in n:
		var x := corner.x + (i + 0.5) * size / n
		var z := corner.y + (j + 0.5) * size / n
		heights.append(height(x, z))
		if heights[-1] < WATER: water += 1.0
		else:
			wet += flooded(x, z)
			open += clearing(x, z)
	var k := 1.0 / (n * n)
	heights.sort()
	var closed := 1.0 - (water + open) * k
	return {"heights": heights, "water": _much_water(water * k), "flooded": minf(1.3, wet * k / 0.3), "clearing": clampf(open * k / 0.12, 0.15, 1.3),
		"forest": clampf(closed / 0.8, 0.3, 1.15), "canopy": clampf(closed / 0.8, 0.3, 1.15)}

static func _much_water(share: float) -> float: return minf(1.3, share / 0.13)
## How much water a square holds when the river stands this high. heights: from habitat().
static func water_at(heights: PackedFloat32Array, level: float) -> float: return _much_water(heights.bsearch(level) / float(heights.size()))
