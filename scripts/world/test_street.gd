class_name TestStreet
extends Node3D
## The test street ("proefstraat", user 2026-12-23): one small piece of the proposed coastal valley town, to judge the new
## style and to compare Godot with Unreal. A winding road with height differences (closed loop, ~1 lap = 350 m), a
## river in a gorge with a waterfall, two stone bridges, a square with shops, houses on the slope, a boulevard, a
## beach with a jetty and a lighthouse.
##
## Stands alone, far outside the map (ORIGIN): nothing of the real map is touched. Only made by TestStreetScenario
## (F9 "proefstraat", solo). Local frame: +X east, +Z south (the sea), y 0 = sea level.
## Everything follows from the numbers below: `height(x, z)` is the finished terrain (roads, building plots and the river
## are pressed into it on a 1 m grid), `road` the centre line every 0.5 m.

const ORIGIN := Vector3(1500, 0, 0)
## Centre line of the loop, clockwise seen from above (x, y, z).
const LOOP: Array[Vector3] = [
	Vector3(-62, 7.4, -8), Vector3(-58, 8.8, -24), Vector3(-42, 9.3, -32), Vector3(-22, 8.4, -30), Vector3(-2, 6.9, -23),
	Vector3(18, 6.0, -17), Vector3(38, 5.6, -19), Vector3(57, 4.9, -10), Vector3(66, 3.9, 9), Vector3(56, 3.0, 26),
	Vector3(36, 2.7, 32), Vector3(16, 2.8, 32), Vector3(-6, 2.5, 33), Vector3(-30, 2.7, 29), Vector3(-52, 4.7, 18)]
const LANE: float = 3.3        # half the asphalt
const WALK: float = 2.3        # sidewalk width
const EDGE: float = LANE + WALK
const KERB: float = 0.15
const X0: int = -120
const X1: int = 120
const Z0: int = -96
const Z1: int = 88
const NX: int = X1 - X0 + 1
const NZ: int = Z1 - Z0 + 1
const RIVER_TOP: float = -62.0  # the waterfall
const SQUARE := Rect2(-36, -7, 31, 20)
const SQUARE_Y: float = 4.4
const SHOP_ROW: Array = [  # [width, floors, wall, wall colour, roof, roof material, sign, awning colour, floors enterable]
	[7.5, 3, "plaster", "plaster_pink", "gable", "roof_red", "BAKERY", Color(0.80, 0.36, 0.30), false],
	[7.0, 2, "plaster", "plaster_cream", "hip", "roof_dark", "CAFE", Color(0.18, 0.42, 0.40), true],
	[8.0, 3, "plaster", "plaster_blue", "gable", "roof_dark", "BOOKS", Color(0.20, 0.30, 0.52), false],
	[7.0, 3, "brick_white", "brick_white", "hip", "roof_red", "FLOWERS", Color(0.32, 0.50, 0.28), false]]
## Houses along the loop: [near x, near z, side (-1 = outside, 1 = inside), width, floors, setback, look index, shop sign].
const HOUSES: Array = [
	[-50, -30, -1, 7.0, 2, 2.0, 0, ""], [-41.5, -32, -1, 7.5, 3, 2.0, 1, ""], [-33, -32, -1, 7.0, 2, 2.0, 2, ""],
	[-25, -31, -1, 7.5, 3, 2.0, 3, ""], [-16.5, -28.5, -1, 7.0, 2, 2.0, 4, ""], [-8, -25, -1, 7.0, 2, 2.0, 5, ""],
	[33, -19, -1, 7.5, 2, 2.0, 6, ""], [42, -18, -1, 7.0, 3, 2.0, 1, ""], [52, -13, -1, 8.0, 2, 2.5, 7, ""],
	[62, -3, -1, 7.5, 3, 2.5, 3, ""],
	[52, 28, 1, 7.5, 3, 0.2, 5, "SURF SHOP"], [43.5, 31, 1, 7.5, 4, 0.2, 2, ""], [35, 32, 1, 8.0, 3, 0.2, 0, "BAR MARINA"],
	[42, -18, 1, 7.0, 2, 1.5, 4, ""], [51, -14, 1, 7.0, 2, 1.5, 0, ""],
	[-62, -10, -1, 8.0, 2, 3.0, 7, ""], [-58, 7, -1, 7.5, 3, 3.0, 6, ""]]
const LOOKS: Array = [  # wall, colour, roof type, roof material, door colour
	["plaster", "plaster_pink", "gable", "roof_red", "door_green"], ["plaster", "plaster_cream", "hip", "roof_red", "door_blue"],
	["plaster", "plaster_blue", "gable", "roof_dark", "door_red"], ["brick_mixed", "brick_red", "gable", "roof_dark", "door_blue"],
	["brick_white", "brick_white", "hip", "roof_dark", "door_green"], ["plaster", "plaster_green", "gable", "roof_red", "door_red"],
	["brick_yellow", "brick_yellow", "gable", "roof_dark", "door_green"], ["plaster", "brick_white", "hip", "roof_red", "door_blue"]]
const SWATCH_OF: Dictionary = {"brick_mixed": "brick_red", "brick_yellow": "brick_yellow", "brick_white": "brick_white",
	"plaster": "plaster_cream"}

var road := PackedVector3Array()   # centre line, STEP m apart, closed
const STEP: float = 0.5
var walkers: Array[Dictionary] = []
var _h := PackedFloat32Array()
var _road_d := PackedFloat32Array()
var _keep := PackedByteArray()     # 1 = no grass / trees here (plots, paths, square)
var _noise := FastNoiseLite.new()
var _rng := RandomNumberGenerator.new()
var _plots: Array[Dictionary] = []  # {pos, yaw, w, d, house}
var _paths: Array[Dictionary] = []  # {pts, w, key, steps}


func _ready() -> void:
	name = "TestStreet"
	position = ORIGIN
	var t0: int = Time.get_ticks_msec()
	_rng.seed = 2312
	_noise.seed = 11
	_noise.frequency = 0.012
	_noise.fractal_octaves = 4
	_make_road()
	_make_plots()
	_make_paths()
	_make_heights()
	_build_terrain()
	_build_far()
	_build_road()
	_build_bridges()
	_build_square()
	_build_paths()
	_build_houses()
	_build_water()
	_build_coast()
	_build_green()
	_build_street_life()
	print("[TestStreet] built in %d ms, loop %.0f m, %d plots, %d walkers" % [Time.get_ticks_msec() - t0, road.size() * STEP, _plots.size(), walkers.size()])


# --- Shape of the land ---------------------------------------------------------------------------

static func coast_z(x: float) -> float:
	return 55.0 + 6.0 * sin(x * 0.03 + 0.6) + 15.0 * exp(-pow((x - 88.0) / 20.0, 2.0)) + 190.0 * smoothstep(125.0, 330.0, absf(x))


static func river_x(z: float) -> float:
	return 18.0 + 4.5 * sin(z * 0.055 + 0.3)


## Land without roads, plots and river.
func natural(x: float, z: float) -> float:
	var n: float = _noise.get_noise_2d(x, z)
	var d: float = coast_z(x) - z
	if d < 0.0:
		return maxf(-6.0, d * 0.11)
	var y: float = minf(d, 10.0) * 0.13
	if d <= 10.0:
		return y
	d -= 10.0
	y += 7.6 * (1.0 - exp(-d / 62.0)) + n * 1.4 * smoothstep(0.0, 25.0, d)
	y += 5.0 * exp(-(pow((x - 90.0) / 15.0, 2.0) + pow((z - 50.0) / 13.0, 2.0)))  # the headland
	y += 17.0 * smoothstep(-40.0, -92.0, z) + 9.0 * smoothstep(-74.0, -118.0, x) + 8.0 * smoothstep(80.0, 122.0, x) * smoothstep(60.0, 10.0, z)
	# The mountains round the valley.
	var away: float = maxf(maxf(-z - 90.0, absf(x) - 115.0), 0.0)
	if away > 0.0:
		var ridge: float = 1.0 - absf(_noise.get_noise_2d(x * 0.55 + 300.0, z * 0.55))
		y += (150.0 * smoothstep(20.0, 420.0, away) * (0.35 + 0.65 * ridge * ridge) + 14.0 * smoothstep(0.0, 60.0, away) * (1.0 + n)) \
				* smoothstep(0.0, 70.0, d)
	return y


func _make_road() -> void:
	var c := Curve3D.new()
	c.bake_interval = 0.2
	var n: int = LOOP.size()
	for i: int in n + 1:
		var p: Vector3 = LOOP[i % n]
		var t: Vector3 = (LOOP[(i + 1) % n] - LOOP[(i - 1 + n) % n]) / 6.0
		c.add_point(p, -t, t)
	var count: int = roundi(c.get_baked_length() / STEP)
	for i: int in count:
		road.append(c.sample_baked(c.get_baked_length() * i / count, true))


## Unit vector to the right of the driving direction at point i.
func right(i: int) -> Vector3:
	var n: int = road.size()
	var d: Vector3 = road[(i + 2) % n] - road[(i - 2 + n) % n]
	return Vector3(-d.z, 0.0, d.x).normalized()


func nearest_i(x: float, z: float) -> int:
	var best: int = 0
	var bd: float = INF
	for i: int in road.size():
		var d: float = Vector2(road[i].x - x, road[i].z - z).length_squared()
		if d < bd:
			bd = d
			best = i
	return best


func road_point(i: int, side: float, lift: float = 0.0) -> Vector3:
	var k: int = posmod(i, road.size())
	return road[k] + right(k) * side + Vector3.UP * lift


func _make_plots() -> void:
	var x: float = SQUARE.position.x + 0.7
	for s: Array in SHOP_ROW:
		_plots.append({"pos": Vector3(x + float(s[0]) / 2.0, SQUARE_Y + 0.12, SQUARE.position.y), "yaw": 0.0, "w": s[0], "d": 9.0, "shop": s})
		x += float(s[0])
	for h: Array in HOUSES:
		var i: int = nearest_i(h[0], h[1])
		var r: Vector3 = right(i)
		var side: float = h[2]
		var p: Vector3 = road[i] + r * side * (EDGE + float(h[5]))
		p.y = road[i].y + (KERB if float(h[5]) < 1.0 else 0.3)
		var face: Vector3 = -r * side
		_plots.append({"pos": p, "yaw": atan2(face.x, face.z), "w": h[3], "d": 9.0, "house": h})


func _make_paths() -> void:
	var south: int = nearest_i(-20, 30)
	var west: int = nearest_i(-57, 4)
	_paths.append({"pts": [Vector3(-20, SQUARE_Y, SQUARE.end.y - 0.3), road_point(south, EDGE - 0.2, KERB)], "w": 4.0, "steps": true})
	_paths.append({"pts": [road_point(west, EDGE - 0.2, KERB), Vector3(-44, 5.0, 3), Vector3(SQUARE.position.x + 0.3, SQUARE_Y, 3)], "w": 3.0, "steps": false})
	var up: int = nearest_i(-3.5, -23.5)
	_paths.append({"pts": [road_point(up, EDGE - 0.2, KERB), Vector3(-2.2, 5.6, -10), Vector3(-1.5, SQUARE_Y + 0.1, -2), Vector3(-5.3, SQUARE_Y, 0)], "w": 2.4, "steps": true})
	var east: int = nearest_i(63, 17)
	_paths.append({"pts": [road_point(east, -EDGE + 0.2, KERB), Vector3(74, 5.0, 28), Vector3(82, 6.6, 38), Vector3(88, natural(88, 47), 47)], "w": 2.2, "steps": false})
	var beach: int = nearest_i(-24, 30)
	_paths.append({"pts": [road_point(beach, -EDGE + 0.2, KERB), Vector3(-24.5, 1.1, 42)], "w": 3.4, "steps": true})
	var jetty: int = nearest_i(4, 33)
	_paths.append({"pts": [road_point(jetty, -EDGE + 0.2, KERB), Vector3(2, 1.25, 46)], "w": 3.0, "steps": true})


func _idx(ix: int, iz: int) -> int:
	return (iz - Z0) * NX + (ix - X0)


func _make_heights() -> void:
	_h.resize(NX * NZ)
	_road_d.resize(NX * NZ)
	_road_d.fill(99.0)
	_keep.resize(NX * NZ)
	var road_y := PackedFloat32Array()
	road_y.resize(NX * NZ)
	for i: int in road.size():
		var p: Vector3 = road[i]
		for iz: int in range(maxi(Z0, floori(p.z) - 15), mini(Z1, ceili(p.z) + 15) + 1):
			for ix: int in range(maxi(X0, floori(p.x) - 15), mini(X1, ceili(p.x) + 15) + 1):
				var k: int = _idx(ix, iz)
				var d: float = Vector2(ix - p.x, iz - p.z).length()
				if d < _road_d[k]:
					_road_d[k] = d
					road_y[k] = p.y
	for iz: int in range(Z0, Z1 + 1):
		for ix: int in range(X0, X1 + 1):
			var k: int = _idx(ix, iz)
			var y: float = natural(ix, iz)
			var d: float = _road_d[k]
			if d < 16.0:
				y = lerpf(road_y[k] + lerpf(-0.35, 0.08, smoothstep(EDGE - 0.9, EDGE + 0.7, d)), y, smoothstep(EDGE + 1.0, 16.0, d))
			_h[k] = y
	# Plots, the square and the paths (never into the road itself).
	_stamp(Vector3(SQUARE.get_center().x, SQUARE_Y - 0.12, SQUARE.get_center().y), 0.0, SQUARE.size.x / 2.0 + 0.3, SQUARE.size.y / 2.0 + 0.3, 6.0)
	for p: Dictionary in _plots:
		var b := Basis(Vector3.UP, p["yaw"])
		var c: Vector3 = (p["pos"] as Vector3) + b * Vector3(0, 0, -float(p["d"]) / 2.0)
		_stamp(c - Vector3.UP * 0.06, p["yaw"], float(p["w"]) / 2.0 + 0.6, float(p["d"]) / 2.0 + 0.6, 4.0)
	for p: Dictionary in _paths:
		var pts: Array = p["pts"]
		for s: int in pts.size() - 1:
			var a: Vector3 = pts[s]
			var b: Vector3 = pts[s + 1]
			for t: int in ceili(a.distance_to(b)):
				var q: Vector3 = a.lerp(b, t / a.distance_to(b))
				_stamp(q - Vector3.UP * 0.2, 0.0, float(p["w"]) / 2.0 + 0.2, float(p["w"]) / 2.0 + 0.2, 1.6)
	# The river: a flat bed with steep banks, from the waterfall to the sea.
	for iz: int in range(Z0, Z1 + 1):
		if iz < RIVER_TOP - 4.0:
			continue
		for ix: int in range(-6, 44):
			var k: int = _idx(ix, iz)
			var d: float = absf(ix - river_x(iz)) + (1.0 - smoothstep(RIVER_TOP - 4.0, RIVER_TOP + 2.0, iz)) * 9.0
			var bank: float = smoothstep(3.6, 8.6 + 2.0 * maxf(0.0, _noise.get_noise_2d(ix * 6.0, iz * 6.0)), d)
			if _h[k] > -1.5:
				_h[k] = lerpf(-1.5, _h[k], bank)
			if bank < 1.0:
				_keep[k] = 1


## Presses a flat rectangle (half sizes hx, hz, turned by yaw) at height c.y into the terrain, `fade` m soft edge.
func _stamp(c: Vector3, yaw: float, hx: float, hz: float, fade: float) -> void:
	var inv := Basis(Vector3.UP, -yaw)
	var r: float = Vector2(hx, hz).length() + fade
	for iz: int in range(maxi(Z0, floori(c.z - r)), mini(Z1, ceili(c.z + r)) + 1):
		for ix: int in range(maxi(X0, floori(c.x - r)), mini(X1, ceili(c.x + r)) + 1):
			var l: Vector3 = inv * Vector3(ix - c.x, 0, iz - c.z)
			var d: float = Vector2(maxf(absf(l.x) - hx, 0.0), maxf(absf(l.z) - hz, 0.0)).length()
			if d >= fade:
				continue
			var k: int = _idx(ix, iz)
			var w: float = (1.0 - smoothstep(0.0, fade, d)) * smoothstep(EDGE, EDGE + 1.6, _road_d[k])
			_h[k] = lerpf(_h[k], c.y, w)
			if d < 0.9:
				_keep[k] = 1


## The finished terrain at (x, z), local metres.
func height(x: float, z: float) -> float:
	if x <= X0 or x >= X1 or z <= Z0 or z >= Z1:
		return natural(x, z)
	var ix: int = floori(x)
	var iz: int = floori(z)
	var fx: float = x - ix
	var fz: float = z - iz
	var k: int = _idx(ix, iz)
	return lerpf(lerpf(_h[k], _h[k + 1], fx), lerpf(_h[k + NX], _h[k + NX + 1], fx), fz)


# --- Terrain ---------------------------------------------------------------------------------------

func _grid_mesh(nx: int, nz: int, at: Callable, skip: Callable) -> ArrayMesh:
	var v := PackedVector3Array()
	var n := PackedVector3Array()
	v.resize(nx * nz)
	n.resize(nx * nz)
	for iz: int in nz:
		for ix: int in nx:
			v[iz * nx + ix] = at.call(ix, iz)
	for iz: int in nz:
		for ix: int in nx:
			var dx: Vector3 = v[iz * nx + mini(ix + 1, nx - 1)] - v[iz * nx + maxi(ix - 1, 0)]
			var dz: Vector3 = v[mini(iz + 1, nz - 1) * nx + ix] - v[maxi(iz - 1, 0) * nx + ix]
			n[iz * nx + ix] = dz.cross(dx).normalized()
	var idx := PackedInt32Array()
	for iz: int in nz - 1:
		for ix: int in nx - 1:
			if skip.is_valid() and skip.call(ix, iz):
				continue
			var a: int = iz * nx + ix
			idx.append_array([a, a + 1, a + nx + 1, a, a + nx + 1, a + nx])
	var arr: Array = []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = v
	arr[Mesh.ARRAY_NORMAL] = n
	arr[Mesh.ARRAY_INDEX] = idx
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	return m


func _terrain_material() -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = load("res://prefabs/materials/shaders/valley_terrain.gdshader")
	return m


func _body(node_name: String) -> StaticBody3D:
	var b := get_node_or_null(node_name) as StaticBody3D
	if b == null:
		b = StaticBody3D.new()
		b.name = node_name
		add_child(b)
	return b


func _mesh(node_name: String, mesh: Mesh, collide: bool = false, shadow: bool = true) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.name = node_name
	mi.mesh = mesh
	if not shadow:
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
	if collide:
		var cs := CollisionShape3D.new()
		var sh: ConcavePolygonShape3D = mesh.create_trimesh_shape()
		sh.backface_collision = true
		cs.shape = sh
		_body("Solid").add_child(cs)
	return mi


func _build_terrain() -> void:
	var mat: ShaderMaterial = _terrain_material()
	set_meta(&"terrain_mat", mat)
	# Pieces of 48 x 46 m, so what is behind you is not drawn.
	for pz: int in 4:
		for px: int in 5:
			var ox: int = X0 + px * 48
			var oz: int = Z0 + pz * 46
			var mi: MeshInstance3D = _mesh("Terrain%d%d" % [px, pz], _grid_mesh(49, 47,
					func(ix: int, iz: int) -> Vector3: return Vector3(ox + ix, _h[_idx(ox + ix, oz + iz)], oz + iz), Callable()))
			mi.material_override = mat
	var shape := HeightMapShape3D.new()
	shape.map_width = NX
	shape.map_depth = NZ
	shape.map_data = _h
	var cs := CollisionShape3D.new()
	cs.shape = shape
	cs.position = Vector3((X0 + X1) / 2.0, 0, (Z0 + Z1) / 2.0)
	_body("Ground").add_child(cs)
	# Nobody walks out of the test street (sea and mountains).
	for w: Array in [[Vector3(X0 + 6, 20, 0), Vector3(1, 80, 220)], [Vector3(X1 - 6, 20, 0), Vector3(1, 80, 220)],
			[Vector3(0, 20, Z0 + 5), Vector3(240, 80, 1)], [Vector3(0, 20, Z1 - 5), Vector3(240, 80, 1)]]:
		var box := BoxShape3D.new()
		box.size = w[1]
		var c := CollisionShape3D.new()
		c.shape = box
		c.position = w[0]
		_body("Ground").add_child(c)


## The valley sides, the mountains and the sea bed outside the detailed part (12 m cells).
func _build_far() -> void:
	const CELL: float = 12.0
	var fx0: float = -720.0
	var fz0: float = -696.0
	var mi: MeshInstance3D = _mesh("FarLand", _grid_mesh(121, 93, func(ix: int, iz: int) -> Vector3:
			var x: float = fx0 + ix * CELL
			var z: float = fz0 + iz * CELL
			var inner: bool = x > X0 - 1 and x < X1 + 1 and z > Z0 - 1 and z < Z1 + 1
			return Vector3(x, natural(x, z) - (3.0 if inner else 0.35), z),
			func(ix: int, iz: int) -> bool:
				var x: float = fx0 + ix * CELL
				var z: float = fz0 + iz * CELL
				return x >= X0 and x + CELL <= X1 and z >= Z0 and z + CELL <= Z1), false, false)
	mi.material_override = get_meta(&"terrain_mat")


# --- Road ------------------------------------------------------------------------------------------

func _strip(b: MeshBuilder, key: StringName, i: int, o0: float, o1: float, y0: float, y1: float) -> void:
	var j: int = i + 2
	b.poly(key, PackedVector3Array([road_point(i, o0, y0), road_point(i, o1, y1), road_point(j, o1, y1), road_point(j, o0, y0)]),
			Vector3.UP, PackedVector2Array([Vector2(o0, i * STEP), Vector2(o1, i * STEP), Vector2(o1, j * STEP), Vector2(o0, j * STEP)]))


## Where a sidewalk is lowered for a crossing.
func crossings() -> Array[int]:
	return [nearest_i(-20, 30), nearest_i(-56, 4), nearest_i(-4, -24), nearest_i(4, 33), nearest_i(63, 17)]


func _build_road() -> void:
	var n: int = road.size()
	var cross: Array[int] = crossings()
	var pieces: int = 8
	for p: int in pieces:
		var b := MeshBuilder.new()
		for i: int in range(p * n / pieces / 2 * 2, (p + 1) * n / pieces / 2 * 2, 2):
			_strip(b, &"asphalt", i, -LANE, LANE, 0.0, 0.0)
			for s: float in [-1.0, 1.0]:
				_strip(b, &"curb", i, s * LANE, s * (LANE + 0.22), KERB, KERB)
				_strip(b, &"sidewalk", i, s * (LANE + 0.22), s * EDGE, KERB, KERB)
				var inner: Vector3 = -right(posmod(i, n)) * s
				b.quad(&"curb", road_point(i, s * LANE, -0.02), road_point(i + 2, s * LANE, -0.02), road_point(i + 2, s * LANE, KERB),
						road_point(i, s * LANE, KERB), inner)
				b.quad(&"bluestone", road_point(i, s * EDGE, -1.1), road_point(i + 2, s * EDGE, -1.1), road_point(i + 2, s * EDGE, KERB),
						road_point(i, s * EDGE, KERB), -inner)
			var near_cross: bool = cross.any(func(c: int) -> bool: return absi(c - i) < 9)
			if i % 12 < 6 and not near_cross:
				_strip(b, &"road_marking", i, -0.07, 0.07, 0.012, 0.012)
		_mesh("Road%d" % p, b.build(), true)
	var z := MeshBuilder.new()
	for c: int in cross:
		var o: float = -LANE + 0.45
		while o < LANE - 0.3:
			var a: int = c - 3
			z.quad(&"road_marking", road_point(a, o, 0.014), road_point(a, o + 0.5, 0.014), road_point(c + 3, o + 0.5, 0.014), road_point(c + 3, o, 0.014), Vector3.UP)
			o += 1.0
	_mesh("Zebras", z.build(), false, false)


## Stone arch bridges where the loop crosses the river: parapets + the arched side walls.
func _build_bridges() -> void:
	var n: int = road.size()
	for at: Vector2 in [Vector2(18, -17), Vector2(16, 32)]:
		var mid: int = nearest_i(river_x(at.y), at.y)
		var half: int = 24  # points (0.5 m) each way
		var b := MeshBuilder.new()
		for i: int in range(mid - half, mid + half, 2):
			var u0: float = float(i - mid + half) / (half * 2)
			var u1: float = float(i + 2 - mid + half) / (half * 2)
			var y0: float = _arch_drop(u0, road[posmod(i, n)].y)
			var y1: float = _arch_drop(u1, road[posmod(i + 2, n)].y)
			for s: float in [-1.0, 1.0]:
				var out: Vector3 = right(posmod(i, n)) * s
				var o: float = s * (EDGE + 0.35)
				var o_in: float = s * EDGE
				b.quad(&"brick_old", road_point(i, o, -y0), road_point(i + 2, o, -y1), road_point(i + 2, o, 1.0), road_point(i, o, 1.0), out)
				b.quad(&"brick_old", road_point(i, o_in, KERB), road_point(i + 2, o_in, KERB), road_point(i + 2, o_in, 1.0), road_point(i, o_in, 1.0), -out)
				# Coping, and a paler ring along the arch.
				b.quad(&"curb", road_point(i, o_in - s * 0.08, 1.12), road_point(i + 2, o_in - s * 0.08, 1.12), road_point(i + 2, o + s * 0.08, 1.12), road_point(i, o + s * 0.08, 1.12), Vector3.UP)
				b.quad(&"curb", road_point(i, o + s * 0.08, 1.0), road_point(i + 2, o + s * 0.08, 1.0), road_point(i + 2, o + s * 0.08, 1.12), road_point(i, o + s * 0.08, 1.12), out)
				b.quad(&"curb", road_point(i, o_in - s * 0.08, 1.0), road_point(i + 2, o_in - s * 0.08, 1.0), road_point(i + 2, o_in - s * 0.08, 1.12), road_point(i, o_in - s * 0.08, 1.12), -out)
				b.quad(&"curb", road_point(i, o + s * 0.05, -y0), road_point(i + 2, o + s * 0.05, -y1), road_point(i + 2, o + s * 0.05, -y1 + 0.38), road_point(i, o + s * 0.05, -y0 + 0.38), out)
			b.quad(&"bluestone", road_point(i, -EDGE - 0.35, -y0), road_point(i, EDGE + 0.35, -y0), road_point(i + 2, EDGE + 0.35, -y1), road_point(i + 2, -EDGE - 0.35, -y1), Vector3.DOWN)
		# A stone post at each end.
		for i: int in [mid - half, mid + half]:
			for s: float in [-1.0, 1.0]:
				var p: Vector3 = road_point(i, s * (EDGE + 0.18), 0.5)
				b.box(&"curb", p, Vector3(0.62, 1.9, 0.62), 0.05)
				b.box(&"curb", p + Vector3.UP * 1.05, Vector3(0.8, 0.2, 0.8), 0.05)
		_mesh("Bridge%d" % mid, b.build(), true)


## Depth of the bridge's underside below the deck (u 0..1 along the bridge): a round arch between two abutments.
static func _arch_drop(u: float, deck: float) -> float:
	var t: float = (u - 0.5) / 0.36
	if absf(t) >= 1.0:
		return deck + 1.2
	return lerpf(deck + 0.1, 0.75, sqrt(1.0 - t * t))


# --- Square, paths ---------------------------------------------------------------------------------

func _add(path: String, pos: Vector3, yaw: float = 0.0, props: Dictionary = {}) -> Node3D:
	var n := (load(path) as PackedScene).instantiate() as Node3D
	for k: String in props:
		n.set(k, props[k])
	n.position = pos
	n.rotation.y = yaw
	add_child(n)
	return n


func _build_square() -> void:
	var b := MeshBuilder.new()
	var y: float = SQUARE_Y + 0.12
	var a: Vector2 = SQUARE.position
	var e: Vector2 = SQUARE.end
	b.box_mm(&"cobbles", Vector3(a.x, SQUARE_Y - 0.9, a.y), Vector3(e.x, y, e.y))
	b.box_mm(&"curb", Vector3(a.x - 0.25, SQUARE_Y - 0.9, a.y), Vector3(a.x, y + 0.02, e.y))
	# A ring of pale stone round the fountain and a border.
	var c := Vector3(-20.5, y, 4.0)
	for i: int in 40:
		var t0: float = TAU * i / 40.0
		var t1: float = TAU * (i + 1) / 40.0
		for r: Vector2 in [Vector2(3.4, 4.0), Vector2(5.6, 5.9)]:
			b.quad(&"curb", c + Vector3(cos(t0) * r.x, 0.01, sin(t0) * r.x), c + Vector3(cos(t0) * r.y, 0.01, sin(t0) * r.y),
					c + Vector3(cos(t1) * r.y, 0.01, sin(t1) * r.y), c + Vector3(cos(t1) * r.x, 0.01, sin(t1) * r.x), Vector3.UP)
	# Low wall on the south and east side with openings at the stairs.
	for w: Array in [[a.x, -23.0, e.y - 0.4, e.y], [-17.0, e.x, e.y - 0.4, e.y]]:
		b.box_mm(&"brick_old", Vector3(w[0], y, w[2]), Vector3(w[1], y + 0.55, w[3]))
		b.box_mm(&"curb", Vector3(float(w[0]) - 0.06, y + 0.55, float(w[2]) - 0.06), Vector3(float(w[1]) + 0.06, y + 0.66, float(w[3]) + 0.06), 0.03)
	b.box_mm(&"brick_old", Vector3(e.x - 0.4, y, 5.5), Vector3(e.x, y + 0.55, e.y - 0.4))
	b.box_mm(&"curb", Vector3(e.x - 0.46, y + 0.55, 5.4), Vector3(e.x + 0.06, y + 0.66, e.y - 0.4), 0.03)
	# The fountain: basin, column, two bowls.
	b.cylinder(&"curb", c, c + Vector3.UP * 0.55, 2.6, 2.5, 24)
	b.cylinder(&"bluestone", c + Vector3.UP * 0.55, c + Vector3.UP * 0.62, 2.7, 2.7, 24)
	b.cylinder(&"curb", c + Vector3.UP * 0.5, c + Vector3.UP * 2.6, 0.32, 0.2, 12)
	b.cylinder(&"curb", c + Vector3.UP * 1.35, c + Vector3.UP * 1.7, 0.3, 1.25, 20)
	b.cylinder(&"curb", c + Vector3.UP * 2.3, c + Vector3.UP * 2.5, 0.2, 0.65, 16)
	b.sphere(&"curb", c + Vector3.UP * 2.75, 0.22)
	_mesh("Square", b.build(), true)
	var w := MeshBuilder.new()
	w.cylinder(&"curb", c + Vector3.UP * 0.63, c + Vector3.UP * 0.645, 2.35, 2.35, 24)
	w.cylinder(&"curb", c + Vector3.UP * 1.7, c + Vector3.UP * 1.715, 1.15, 1.15, 20)
	var wm: MeshInstance3D = _mesh("FountainWater", w.build(), false, false)
	wm.material_override = _fall_material(0.0)
	var jets := MeshBuilder.new()
	jets.cylinder(&"curb", c + Vector3.UP * 0.62, c + Vector3.UP * 1.72, 1.32, 1.24, 20, false)
	jets.cylinder(&"curb", c + Vector3.UP * 1.72, c + Vector3.UP * 2.5, 0.78, 0.66, 16, false)
	_mesh("FountainJets", jets.build(), false, false).material_override = _fall_material(0.55)
	# Trees in stone rings, benches, planters.
	for p: Vector2 in [Vector2(-31.5, -1.5), Vector2(-31.5, 9.0), Vector2(-9.5, 9.0), Vector2(-9.0, -1.5)]:
		_add("res://prefabs/nature/tree_medium.tscn", Vector3(p.x, y, p.y), 0.0, {"tree_seed": int(p.x * 3 + p.y) + 200, "height": 6.6, "crown_radius": 2.5})
		var ring := MeshBuilder.new()
		ring.cylinder(&"curb", Vector3(p.x, y - 0.02, p.y), Vector3(p.x, y + 0.32, p.y), 1.0, 0.95, 16)
		ring.cylinder(&"soil", Vector3(p.x, y + 0.3, p.y), Vector3(p.x, y + 0.34, p.y), 0.82, 0.82, 16)
		_mesh("TreeRing", ring.build(), true)
	for p: Array in [[-26.0, 9.8, PI], [-14.6, 9.8, PI], [-28.2, 3.8, PI / 2], [-12.8, 3.8, -PI / 2]]:
		_add("res://prefabs/props/bench.tscn", Vector3(p[0], y, p[1]), p[2])
	# Terraces in front of the shops: parasols, tables, chairs.
	var pal: Array[Color] = [Color(0.86, 0.36, 0.30), Color(0.95, 0.93, 0.86), Color(0.22, 0.46, 0.48), Color(0.95, 0.76, 0.32)]
	var t := MeshBuilder.new()
	for i: int in 6:
		var p := Vector3([-26.6, -23.6, -20.6, -17.2, -13.8, -10.8][i], y, -3.4 + 0.5 * (i % 2))
		_parasol(t, p, pal[i % 4], 1.45)
		t.color = Color(0.92, 0.9, 0.85)
		t.cylinder(&"item_matte", p + Vector3.UP * 0.7, p + Vector3.UP * 0.74, 0.45, 0.45, 14)
		for s: float in [-1.0, 1.0]:
			_chair(t, p + Vector3(s * 0.85, 0, 0.1), s * -PI / 2.0, pal[(i + 2) % 4])
	_mesh("Terraces", t.build())
	# Strings of lights over the square.
	var l := MeshBuilder.new()
	var glow := MeshBuilder.new()
	var posts: Array[Vector3] = [Vector3(-34.5, y, 12.0), Vector3(-6.0, y, 12.0), Vector3(-33.0, y + 1.0, -7.0), Vector3(-8.0, y + 1.0, -7.0), Vector3(-20.5, y + 1.0, -7.0)]
	for i: int in 2:
		l.cylinder(&"metal_dark", posts[i], posts[i] + Vector3.UP * 5.0, 0.07, 0.05, 8)
	for pair: Array in [[0, 2], [0, 4], [1, 4], [1, 3]]:
		var p0: Vector3 = posts[pair[0]] + Vector3.UP * 4.9
		var p1: Vector3 = posts[pair[1]] + Vector3.UP * 4.3
		var prev: Vector3 = p0
		for k: int in range(1, 15):
			var q: Vector3 = p0.lerp(p1, k / 14.0) + Vector3.DOWN * 1.1 * (1.0 - pow(k / 7.0 - 1.0, 2.0))
			l.cylinder(&"metal_dark", prev, q, 0.012, 0.012, 4, false)
			if k < 14:
				glow.sphere(&"lamp_glow", q + Vector3.DOWN * 0.09, 0.075, 4, 6)
			prev = q
	_mesh("LightStrings", l.build(), false, false)
	_mesh("LightBulbs", glow.build(), false, false)
	for p: Vector3 in [Vector3(-27, y + 3.6, 3), Vector3(-14, y + 3.6, 3)]:
		var o := OmniLight3D.new()
		o.position = p
		o.light_color = Color(1.0, 0.8, 0.55)
		o.light_energy = 1.4
		o.omni_range = 11.0
		o.visible = false
		o.add_to_group(&"street_lights")
		add_child(o)


func _parasol(b: MeshBuilder, p: Vector3, col: Color, r: float) -> void:
	b.color = Color(0.9, 0.88, 0.82)
	b.cylinder(&"item_matte", p, p + Vector3.UP * 2.5, 0.035, 0.035, 6)
	for i: int in 8:
		var a0: float = TAU * i / 8.0
		var a1: float = TAU * (i + 1) / 8.0
		b.color = col if i % 2 == 0 else Color(0.96, 0.94, 0.88)
		var q0: Vector3 = p + Vector3(cos(a0) * r, 2.12, sin(a0) * r)
		var q1: Vector3 = p + Vector3(cos(a1) * r, 2.12, sin(a1) * r)
		b.poly(&"awning", PackedVector3Array([p + Vector3.UP * 2.55, q0, q1]), Vector3.UP)
		b.poly(&"awning", PackedVector3Array([q0, q1, q1 + Vector3.DOWN * 0.14, q0 + Vector3.DOWN * 0.14]), q0 - p - Vector3.UP * 2.1)
	b.color = Color.WHITE


func _chair(b: MeshBuilder, p: Vector3, yaw: float, col: Color) -> void:
	var keep: Transform3D = b.xform
	b.xform = Transform3D(Basis(Vector3.UP, yaw), p)
	b.color = col
	b.box(&"item_matte", Vector3(0, 0.45, 0), Vector3(0.42, 0.05, 0.42), 0.015)
	b.box(&"item_matte", Vector3(0, 0.72, 0.2), Vector3(0.42, 0.4, 0.04), 0.015)
	b.color = Color(0.25, 0.25, 0.27)
	for x: float in [-0.18, 0.18]:
		for z: float in [-0.18, 0.18]:
			b.box(&"item_matte", Vector3(x, 0.22, z), Vector3(0.035, 0.44, 0.035))
	b.xform = keep
	b.color = Color.WHITE


## Paths: a strip of cobbles, or stone steps (with a smooth, invisible ramp to walk on).
func _build_paths() -> void:
	var b := MeshBuilder.new()
	var ramp := PackedVector3Array()
	for path: Dictionary in _paths:
		var pts: Array = path["pts"]
		var half: float = float(path["w"]) / 2.0
		for s: int in pts.size() - 1:
			var a: Vector3 = pts[s]
			var e: Vector3 = pts[s + 1]
			var flat := Vector3(e.x - a.x, 0, e.z - a.z)
			var len_m: float = flat.length()
			var dir: Vector3 = flat / len_m
			var side := Vector3(-dir.z, 0, dir.x) * half
			var lift := Vector3.UP * 0.02
			ramp.append_array([a - side + lift, a + side + lift, e + side + lift, a - side + lift, e + side + lift, e - side + lift])
			var n: int = maxi(1, ceili(absf(e.y - a.y) / 0.17)) if path["steps"] else 1
			for k: int in n:
				var q0: Vector3 = a + dir * len_m * k / n
				var q1: Vector3 = a + dir * len_m * (k + 1) / n
				if path["steps"]:
					var top: float = lerpf(a.y, e.y, (k + 0.5) / n)
					q0.y = top
					q1.y = top
					b.xform = Transform3D(Basis(Vector3.UP, atan2(dir.x, dir.z)), (q0 + q1) / 2.0)
					b.box(&"curb", Vector3(0, -0.3, 0), Vector3(half * 2.0, 0.6, len_m / n + 0.05), 0.02)
					b.xform = Transform3D.IDENTITY
				else:
					b.poly(&"cobbles", PackedVector3Array([q0 - side, q0 + side, q1 + side, q1 - side]), Vector3.UP, PackedVector2Array(), side.normalized(), dir)
					for o: float in [-1.0, 1.0]:
						b.quad(&"curb", q0 + side * o, q1 + side * o, q1 + side * o + Vector3.DOWN * 0.5, q0 + side * o + Vector3.DOWN * 0.5, side * o)
	_mesh("Paths", b.build(), false)
	var sh := ConcavePolygonShape3D.new()
	sh.set_faces(ramp)
	sh.backface_collision = true
	var cs := CollisionShape3D.new()
	cs.shape = sh
	_body("Solid").add_child(cs)


# --- Buildings -------------------------------------------------------------------------------------

static func _tint(mat: String, target: String) -> Color:
	var a: Color = Palette.color(StringName(SWATCH_OF[mat])).srgb_to_linear()
	var t: Color = Palette.color(StringName(target)).srgb_to_linear()
	return Color(t.r / a.r, t.g / a.g, t.b / a.b).linear_to_srgb()


func _build_houses() -> void:
	var i: int = 0
	for p: Dictionary in _plots:
		var b := Building.new()
		b.name = "House%d" % i
		var look: Array
		b.width = p["w"]
		b.depth = p["d"]
		b.string_courses = false
		b.variation_seed = 40 + i
		b.lit_windows = 0.35
		b.side_windows = true
		if p.has("shop"):
			var s: Array = p["shop"]
			look = [s[2], s[3], s[4], s[5], "door_green"]
			b.floors = s[1]
			b.side_windows = i == 0 or i == SHOP_ROW.size() - 1
			b.ground_floor = "shop"
			b.shop_sign = s[6]
			b.awning = true
			b.awning_color = s[7]
			b.enterable = s[8]
			b.public_building = s[8]
			b.chimney = "left" if i % 2 == 0 else "none"
		else:
			var h: Array = p["house"]
			look = LOOKS[h[6]]
			b.floors = h[4]
			b.chimney = ["left", "right", "none"][i % 3]
			b.dormer = i % 3 == 0 and look[2] == "gable"
			b.balcony_bay = 1 if i % 4 == 1 else -1
			b.bay_window_bay = 1 if i % 4 == 2 else -1
			if h[7] != "":
				b.ground_floor = "shop"
				b.shop_sign = h[7]
				b.awning = true
				b.awning_color = Color(0.22, 0.44, 0.56) if i % 2 == 0 else Color(0.84, 0.42, 0.28)
		b.wall_material = look[0]
		b.wall_tint = _tint(look[0], look[1])
		b.roof_type = look[2]
		b.roof_pitch = 38.0
		b.roof_material = look[3]
		b.door_color = Palette.color(StringName(look[4]))
		b.position = p["pos"]
		b.rotation.y = p["yaw"]
		add_child(b)
		# A plinth down into the slope, a front path and flowers for the houses with a front garden.
		var base := MeshBuilder.new()
		var hw: float = float(p["w"]) / 2.0
		base.box_mm(&"bluestone", Vector3(-hw + 0.02, -2.6, -float(p["d"]) + 0.02), Vector3(hw - 0.02, 0.0, -0.02))
		if p.has("house") and float(p["house"][5]) >= 1.0:
			var front: float = p["house"][5]
			var bay: float = float(p["w"]) / maxi(1, roundi(float(p["w"]) / 2.4))
			var dx: float = -hw + bay / 2.0
			base.box_mm(&"sidewalk", Vector3(dx - 0.7, -0.6, 0.0), Vector3(dx + 0.7, -0.03, front + 0.1))
			for f: int in 5:
				var fx: float = lerpf(dx + 1.5, hw - 0.5, f / 4.0)
				_shrub(base, Vector3(fx, -0.25, 0.7), 0.42, f + i)
		var mi: MeshInstance3D = _mesh("Base%d" % i, base.build(), true)
		mi.transform = b.transform
		(_body("Solid").get_child(-1) as CollisionShape3D).transform = b.transform
		if p.has("shop") and p["shop"][8]:
			_cafe_inside(b)
		i += 1


func _shrub(b: MeshBuilder, p: Vector3, r: float, s: int) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = s * 77 + 5
	var flower: StringName = [&"accent_yellow", &"plaster_pink", &"brick_white", &"door_red"][posmod(s, 4)]
	b.blob(&"leaves", p + Vector3.UP * r * 0.7, 1.0, Vector3(r, r * 0.85, r), rng, ArtStyle.colors(["leaf_dark", "leaf", "leaf_light", flower]), 0.14, 1, -0.5)


func _cafe_inside(b: Building) -> void:
	for f: Array in [["dining_table", -1.6, -3.0, 0.0], ["dining_chair", -2.4, -3.0, PI / 2], ["dining_chair", -0.8, -3.0, -PI / 2],
			["dining_table", 1.7, -4.4, 0.0], ["dining_chair", 0.9, -4.4, PI / 2], ["dining_chair", 2.5, -4.4, -PI / 2],
			["low_cabinet", -0.6, -7.2, 0.0], ["low_cabinet", 1.0, -7.2, 0.0], ["steel_shelves", 0.2, -8.3, 0.0], ["potted_plant", 2.7, -1.2, 0.0]]:
		var n := (load("res://prefabs/interiors/%s.tscn" % f[0]) as PackedScene).instantiate() as Node3D
		n.position = Vector3(f[1], 0.15, f[2])
		n.rotation.y = f[3]
		b.add_child(n)
	var l := OmniLight3D.new()
	l.position = Vector3(0, 2.5, -4.5)
	l.light_color = Color(1.0, 0.85, 0.65)
	l.light_energy = 1.3
	l.omni_range = 7.0
	b.add_child(l)


# --- Water + coast ---------------------------------------------------------------------------------

func _fall_material(cut: float) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = load("res://prefabs/materials/shaders/falling_water.gdshader")
	m.set_shader_parameter("cut", cut)
	return m


func _build_water() -> void:
	var m := ShaderMaterial.new()
	m.shader = load("res://prefabs/materials/shaders/coast_water.gdshader")
	var plane := PlaneMesh.new()
	plane.size = Vector2(1400, 1000)
	plane.subdivide_width = 230
	plane.subdivide_depth = 165
	var mi: MeshInstance3D = _mesh("Water", plane, false, false)
	mi.position = Vector3(0, 0, 430)
	mi.material_override = m
	# The waterfall: a curved sheet from the rim into the gorge, and rocks at its foot.
	var x: float = river_x(RIVER_TOP + 1.0)
	var top: float = height(x, RIVER_TOP - 5.0) + 0.15
	var f := MeshBuilder.new()
	var prof: Array[Vector2] = [Vector2(-6.0, top), Vector2(-3.6, top - 0.1), Vector2(-2.2, top - 0.9), Vector2(-1.2, top * 0.62), Vector2(-0.4, top * 0.3), Vector2(0.4, -0.2)]
	for k: int in prof.size() - 1:
		var a: Vector2 = prof[k]
		var b: Vector2 = prof[k + 1]
		f.poly(&"curb", PackedVector3Array([Vector3(x - 2.6, a.y, RIVER_TOP + 3.0 + a.x), Vector3(x + 2.6, a.y, RIVER_TOP + 3.0 + a.x),
				Vector3(x + 2.9, b.y, RIVER_TOP + 3.0 + b.x), Vector3(x - 2.9, b.y, RIVER_TOP + 3.0 + b.x)]), Vector3(0, 0.4, 1),
				PackedVector2Array([Vector2(0, -a.y), Vector2(5.2, -a.y), Vector2(5.2, -b.y), Vector2(0, -b.y)]))
	_mesh("Waterfall", f.build(), false, false).material_override = _fall_material(0.25)
	var mist := CPUParticles3D.new()
	mist.name = "Mist"
	mist.amount = 36
	mist.lifetime = 2.6
	mist.position = Vector3(x, 0.3, RIVER_TOP + 4.0)
	mist.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	mist.emission_box_extents = Vector3(2.6, 0.2, 0.6)
	mist.direction = Vector3(0, 1, 0.6)
	mist.spread = 30.0
	mist.gravity = Vector3(0, -0.4, 0)
	mist.initial_velocity_min = 0.6
	mist.initial_velocity_max = 1.5
	mist.scale_amount_min = 0.5
	mist.scale_amount_max = 1.5
	var sph := SphereMesh.new()
	sph.radius = 0.5
	sph.height = 1.0
	sph.radial_segments = 8
	sph.rings = 4
	var mm := StandardMaterial3D.new()
	mm.albedo_color = Color(1, 1, 1, 0.09)
	mm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	sph.material = mm
	mist.mesh = sph
	mist.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mist)


func _build_coast() -> void:
	var b := MeshBuilder.new()
	# Sea wall of the boulevard: a low balustrade on the outer sidewalk edge, open at the beach stairs.
	var from: int = nearest_i(52, 28)
	var to: int = nearest_i(-46, 22)
	var gaps: Array[int] = [nearest_i(-24, 30), nearest_i(4, 33)]
	var mid: int = nearest_i(river_x(32), 32)
	for i: int in range(from, to, 4):
		if gaps.any(func(g: int) -> bool: return absi(g - i - 2) < 6) or absi(i + 2 - mid) < 27:
			continue
		var p0: Vector3 = road_point(i, -EDGE + 0.12, KERB)
		var p1: Vector3 = road_point(i + 4, -EDGE + 0.12, KERB)
		b.cylinder(&"trim_paint", p0, p0 + Vector3.UP * 0.95, 0.09, 0.07, 8)
		for y: float in [0.5, 0.95]:
			b.cylinder(&"trim_paint", p0 + Vector3.UP * y, p1 + Vector3.UP * y, 0.04, 0.04, 6, false)
	# The jetty.
	var x: float = 2.0
	b.box_mm(&"planks", Vector3(x - 1.5, 1.1, 45.0), Vector3(x + 1.5, 1.25, 74.0))
	b.box_mm(&"planks", Vector3(x - 4.0, 1.1, 72.0), Vector3(x + 4.0, 1.25, 77.0))
	for z: int in range(47, 77, 4):
		for s: float in [-1.55, 1.55]:
			b.color = Color(0.4, 0.29, 0.2)
			b.cylinder(&"item_matte", Vector3(x + s, -4.0, z), Vector3(x + s, 1.9, z), 0.13, 0.13, 8)
	b.color = Color.WHITE
	_mesh("Jetty", b.build(), true)
	# Beach: parasols, towels, sunbeds, a lifeguard chair.
	var t := MeshBuilder.new()
	var cols: Array[Color] = [Color(0.86, 0.34, 0.30), Color(0.20, 0.50, 0.62), Color(0.95, 0.74, 0.30), Color(0.36, 0.60, 0.42)]
	for i: int in 9:
		var px: float = -50.0 + i * 6.2 + (0.0 if i < 8 else 8.0)
		if absf(px + 24.5) < 3.0:
			px += 3.5
		var pz: float = coast_z(px) - 6.5 - 2.6 * (i % 2)
		var p := Vector3(px, height(px, pz) - 0.05, pz)
		_parasol(t, p, cols[i % 4], 1.5)
		for s: float in [-0.9, 0.9]:
			t.color = cols[(i + 1) % 4]
			t.box(&"item_matte", p + Vector3(s, 0.32, 0.3), Vector3(0.62, 0.07, 1.5), 0.02)
			t.xform = Transform3D(Basis(Vector3.RIGHT, 0.9), p + Vector3(s, 0.52, -0.62))
			t.box(&"item_matte", Vector3.ZERO, Vector3(0.62, 0.07, 0.75), 0.02)
			t.xform = Transform3D.IDENTITY
			t.color = Color(0.92, 0.9, 0.85)
			for z: float in [-0.35, 0.9]:
				t.box(&"item_matte", p + Vector3(s, 0.15, z), Vector3(0.55, 0.3, 0.06))
	var lx: float = -36.0
	var lz: float = coast_z(lx) - 4.0
	var lp := Vector3(lx, height(lx, lz), lz)
	t.color = Color(0.94, 0.92, 0.86)
	for sx: float in [-0.7, 0.7]:
		for sz: float in [-0.6, 0.6]:
			t.box(&"item_matte", lp + Vector3(sx, 1.1, sz), Vector3(0.1, 2.4, 0.1))
	t.box(&"item_matte", lp + Vector3(0, 2.3, 0), Vector3(1.7, 0.1, 1.5))
	t.color = cols[0]
	t.box(&"item_matte", lp + Vector3(0, 2.8, -0.65), Vector3(1.7, 0.9, 0.08))
	t.color = Color.WHITE
	_mesh("Beach", t.build())
	_boat(Vector3(-3.2, 0.0, 60.0), 0.1, cols[1], true)
	_boat(Vector3(7.0, 0.0, 66.0), PI - 0.15, cols[0], false)
	_boat(Vector3(-46.0, 0.0, 78.0), 1.2, Color(0.95, 0.94, 0.9), true)
	_boat(Vector3(48.0, 0.0, 82.0), 2.2, cols[2], true)
	_lighthouse(Vector3(90, height(90, 50), 50))


func _boat(p: Vector3, yaw: float, col: Color, sail: bool) -> void:
	var b := MeshBuilder.new()
	var ribs: Array = [[-2.4, 0.75, 0.0], [-1.0, 1.0, -0.05], [0.8, 0.95, -0.05], [2.0, 0.55, 0.1], [2.9, 0.02, 0.3]]
	for i: int in ribs.size() - 1:
		var a: Array = ribs[i]
		var c: Array = ribs[i + 1]
		for s: float in [-1.0, 1.0]:
			b.color = col
			b.quad(&"item_matte", Vector3(a[1] * s, 0.7 + a[2], a[0]), Vector3(c[1] * s, 0.7 + c[2], c[0]), Vector3(c[1] * 0.55 * s, -0.25, c[0]), Vector3(a[1] * 0.55 * s, -0.25, a[0]), Vector3(s, -0.2, 0))
			b.color = Color(0.96, 0.94, 0.88)
			b.quad(&"item_matte", Vector3(a[1] * s * 1.04, 0.82 + a[2], a[0]), Vector3(c[1] * s * 1.04, 0.82 + c[2], c[0]), Vector3(c[1] * s * 1.04, 0.66 + c[2], c[0]), Vector3(a[1] * s * 1.04, 0.66 + a[2], a[0]), Vector3(s, 0, 0))
		b.color = Color(0.66, 0.45, 0.28)
		b.quad(&"item_matte", Vector3(-a[1], 0.55 + a[2], a[0]), Vector3(a[1], 0.55 + a[2], a[0]), Vector3(c[1], 0.55 + c[2], c[0]), Vector3(-c[1], 0.55 + c[2], c[0]), Vector3.UP)
	b.color = col
	b.quad(&"item_matte", Vector3(-0.75, 0.7, -2.4), Vector3(0.75, 0.7, -2.4), Vector3(0.41, -0.25, -2.4), Vector3(-0.41, -0.25, -2.4), Vector3.FORWARD)
	if sail:
		b.color = Color(0.5, 0.36, 0.24)
		b.cylinder(&"item_matte", Vector3(0, 0.4, 0.7), Vector3(0, 6.4, 0.7), 0.06, 0.04, 6)
		b.cylinder(&"item_matte", Vector3(0, 1.3, 0.7), Vector3(0, 1.3, -2.2), 0.04, 0.04, 6)
		b.color = Color(0.97, 0.95, 0.9)
		b.poly(&"awning", PackedVector3Array([Vector3(0, 6.2, 0.62), Vector3(0, 1.4, 0.62), Vector3(0.35, 1.4, -2.1)]), Vector3.RIGHT)
		b.color = col
		b.poly(&"awning", PackedVector3Array([Vector3(0, 5.6, 0.78), Vector3(0, 1.0, 0.8), Vector3(0.2, 1.0, 2.6)]), Vector3.RIGHT)
	var mi: MeshInstance3D = _mesh("Boat", b.build())
	mi.position = p
	mi.rotation.y = yaw
	mi.set_meta(&"bob", p.x)
	_boats.append(mi)


var _boats: Array[MeshInstance3D] = []
var _beam: Node3D


func _lighthouse(p: Vector3) -> void:
	var b := MeshBuilder.new()
	b.cylinder(&"bluestone", p + Vector3.DOWN * 1.5, p + Vector3.UP * 0.8, 3.3, 3.0, 20)
	for i: int in 5:
		b.color = Color(0.96, 0.94, 0.9) if i % 2 == 0 else Color(0.80, 0.27, 0.22)
		b.cylinder(&"item_matte", p + Vector3.UP * (0.8 + i * 2.5), p + Vector3.UP * (3.3 + i * 2.5), 2.2 - i * 0.18, 2.02 - i * 0.18, 20, false)
	var top: Vector3 = p + Vector3.UP * 13.3
	b.color = Color(0.25, 0.26, 0.3)
	b.cylinder(&"item_matte", top, top + Vector3.UP * 0.25, 1.9, 1.9, 20)
	for i: int in 12:
		var d := Vector3(cos(TAU * i / 12.0), 0, sin(TAU * i / 12.0)) * 1.8
		b.cylinder(&"item_matte", top + d, top + d + Vector3.UP * 1.1, 0.03, 0.03, 5, false)
		var d2 := Vector3(cos(TAU * (i + 1) / 12.0), 0, sin(TAU * (i + 1) / 12.0)) * 1.8
		b.cylinder(&"item_matte", top + d + Vector3.UP * 1.1, top + d2 + Vector3.UP * 1.1, 0.03, 0.03, 5, false)
	b.cylinder(&"lamp_glow", top + Vector3.UP * 0.25, top + Vector3.UP * 1.9, 0.75, 0.75, 12)
	b.color = Color(0.80, 0.27, 0.22)
	b.cylinder(&"item_matte", top + Vector3.UP * 1.9, top + Vector3.UP * 3.0, 1.35, 0.05, 16)
	b.color = Color.WHITE
	b.box(&"door_paint", p + Vector3(-1.6, 1.7, -1.6), Vector3(0.9, 2.0, 0.9))
	_mesh("Lighthouse", b.build(), true)
	_beam = Node3D.new()
	_beam.position = top + Vector3.UP * 1.1
	add_child(_beam)
	var s := SpotLight3D.new()
	s.spot_range = 90.0
	s.spot_angle = 9.0
	s.light_energy = 6.0
	s.light_color = Color(1.0, 0.92, 0.75)
	s.visible = false
	s.add_to_group(&"street_lights")
	_beam.add_child(s)


# --- Green -----------------------------------------------------------------------------------------

func _free(x: float, z: float, margin: float) -> bool:
	if x < X0 + 2 or x > X1 - 2 or z < Z0 + 2 or z > Z1 - 2:
		return false
	for d: Vector2 in [Vector2.ZERO, Vector2(margin, 0), Vector2(-margin, 0), Vector2(0, margin), Vector2(0, -margin)]:
		var ix: int = clampi(roundi(x + d.x), X0, X1)
		var iz: int = clampi(roundi(z + d.y), Z0, Z1)
		if _keep[_idx(ix, iz)] == 1 or _road_d[_idx(ix, iz)] < EDGE + 0.6:
			return false
	return true


func _slope(x: float, z: float) -> float:
	return Vector2(height(x + 1, z) - height(x - 1, z), height(x, z + 1) - height(x, z - 1)).length() / 2.0


func _multi(node_name: String, mesh: Mesh, list: Array[Transform3D], reach: float, shadow: bool, mat: Material = null) -> void:
	if list.is_empty():
		return
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = mesh
	mm.instance_count = list.size()
	for i: int in list.size():
		mm.set_instance_transform(i, list[i])
	var mi := MultiMeshInstance3D.new()
	mi.name = node_name
	mi.multimesh = mm
	mi.material_override = mat
	if reach > 0.0:
		mi.visibility_range_end = reach
		mi.visibility_range_end_margin = 8.0
	if not shadow:
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)


func _build_green() -> void:
	# Broadleaf trees round the houses and on the slopes.
	var spots: Array[Vector2] = []
	for t: int in 1400:
		if spots.size() >= 62:
			break
		var p := Vector2(_rng.randf_range(-100, 104), _rng.randf_range(-62, 40))
		var y: float = height(p.x, p.y)
		if y < 2.2 or not _free(p.x, p.y, 2.5) or _slope(p.x, p.y) > 0.75:
			continue
		if spots.any(func(q: Vector2) -> bool: return q.distance_to(p) < 6.5) or p.distance_to(Vector2(90, 50)) < 14.0:
			continue
		spots.append(p)
		var kind: String = ["tree_medium", "tree_large", "tree_street"][_rng.randi() % 3]
		_add("res://prefabs/nature/%s.tscn" % kind, Vector3(p.x, y - 0.1, p.y), _rng.randf() * TAU,
				{"tree_seed": _rng.randi() % 900, "leaf_tint": Color.from_hsv(_rng.randf_range(0.17, 0.3), 0.10, 1.05)})
	# Street trees on the sidewalk of the loop, every 17 m on the sea side / the square side.
	for i: int in range(20, road.size(), 34):
		var p: Vector3 = road_point(i, -EDGE - 1.1 if i % 68 == 20 else EDGE + 1.1)
		if _free(p.x, p.z, 0.0) and p.z < 30.0:
			_add("res://prefabs/nature/tree_street.tscn", Vector3(p.x, height(p.x, p.z) - 0.05, p.z), 0.0, {"tree_seed": i})
	# Pines: a wood on the mountain sides.
	var pines: Array[Transform3D] = []
	var snowy: Array[Transform3D] = []
	for t: int in 5200:
		var p := Vector2(_rng.randf_range(-380, 380), _rng.randf_range(-380, 60))
		var y: float = height(p.x, p.y)
		var near: bool = absf(p.x) < 112.0 and p.y > -88.0
		if y < (13.0 if near else 7.0) or y > 78.0 or _noise.get_noise_2d(p.x * 2.2, p.y * 2.2) < -0.1:
			continue
		if near and (not _free(p.x, p.y, 1.5) or spots.any(func(q: Vector2) -> bool: return q.distance_to(p) < 4.0)):
			continue
		if not near and absf(p.x - river_x(p.y)) < 6.0 and p.y > -90.0:
			continue
		var s: float = _rng.randf_range(0.9, 1.7)
		var x := Transform3D(Basis(Vector3.UP, _rng.randf() * TAU).scaled(Vector3(s, s * _rng.randf_range(1.0, 1.35), s)), Vector3(p.x, y - 0.5, p.y))
		if y > 58.0:
			snowy.append(x)
		else:
			pines.append(x)
	_multi("Pines", Mountain._pine_mesh(false), pines, 0.0, true)
	_multi("PinesSnow", Mountain._pine_mesh(true), snowy, 0.0, false)
	# Rocks: in the gorge, along the headland.
	var rocks: Array[Transform3D] = []
	for t: int in 150:
		var z: float = _rng.randf_range(RIVER_TOP + 1.0, 50.0)
		var side: float = -1.0 if _rng.randf() < 0.5 else 1.0
		var x: float = river_x(z) + side * _rng.randf_range(2.9, 6.4)
		if absf(z + 17.0) < 8.0 or absf(z - 32.0) < 8.0:
			continue
		rocks.append(Transform3D(Basis(Vector3.UP, _rng.randf() * TAU).scaled(Vector3.ONE * _rng.randf_range(0.4, 1.35)), Vector3(x, height(x, z) - 0.25, z)))
	for t: int in 46:
		var x: float = _rng.randf_range(70, 112)
		var z: float = coast_z(x) + _rng.randf_range(-4.0, 3.0)
		rocks.append(Transform3D(Basis(Vector3.UP, _rng.randf() * TAU).scaled(Vector3.ONE * _rng.randf_range(0.8, 2.6)), Vector3(x, height(x, z) - 0.4, z)))
	_multi("Rocks", Mountain._rock_mesh(), rocks, 0.0, true)
	# Shrubs, grass tufts and wild flowers, in squares of 24 m (only drawn nearby).
	var shrub := MeshBuilder.new()
	var srng := RandomNumberGenerator.new()
	srng.seed = 5
	shrub.blob(&"leaves", Vector3(0, 0.45, 0), 1.0, Vector3(0.75, 0.6, 0.75), srng, ArtStyle.colors(["leaf_dark", "leaf", "leaf_light"]), 0.14, 1, -0.6)
	shrub.blob(&"leaves", Vector3(0.55, 0.32, 0.2), 1.0, Vector3(0.5, 0.42, 0.5), srng, ArtStyle.colors(["leaf_dark", "leaf", "leaf_light"]), 0.14, 1, -0.6)
	var flower := MeshBuilder.new()
	for f: Array in [[Vector3(0, 0.34, 0), Color(0.96, 0.80, 0.30)], [Vector3(0.22, 0.28, 0.1), Color(0.95, 0.93, 0.88)], [Vector3(-0.12, 0.3, 0.2), Color(0.86, 0.42, 0.44)],
			[Vector3(0.05, 0.26, -0.22), Color(0.62, 0.50, 0.80)]]:
		flower.color = Color(0.35, 0.55, 0.23)
		flower.box(&"item_matte", (f[0] as Vector3) * Vector3(1, 0.5, 1), Vector3(0.02, (f[0] as Vector3).y, 0.02))
		flower.color = f[1]
		flower.sphere(&"item_matte", f[0], 0.055, 3, 6, Vector3(1, 0.6, 1))
	var flower_mesh: ArrayMesh = flower.build()
	var shrub_mesh: ArrayMesh = shrub.build()
	var tufts: ArrayMesh = GrassField._get_tuft_mesh()
	var blades: Material = load("res://prefabs/materials/grass_blades.tres")
	for cz: int in range(-72, 60, 24):
		for cx: int in range(-108, 108, 24):
			var gl: Array[Transform3D] = []
			var fl: Array[Transform3D] = []
			var sl: Array[Transform3D] = []
			for t: int in 900:
				var p := Vector2(cx + _rng.randf() * 24.0, cz + _rng.randf() * 24.0)
				var y: float = height(p.x, p.y)
				if y < 1.75 or not _free(p.x, p.y, 0.4) or _slope(p.x, p.y) > 0.7:
					continue
				var n: float = _noise.get_noise_2d(p.x * 5.0, p.y * 5.0)
				var h: float = _rng.randf_range(0.12, 0.24) * (1.0 + n)
				gl.append(Transform3D(Basis(Vector3.UP, _rng.randf() * TAU).scaled(Vector3(h * 2.6, h, h * 2.6)), Vector3(p.x, y - 0.03, p.y)))
				if t % 9 == 0 and n > 0.05:
					fl.append(Transform3D(Basis(Vector3.UP, _rng.randf() * TAU).scaled(Vector3.ONE * _rng.randf_range(0.8, 1.4)), Vector3(p.x, y - 0.02, p.y)))
				if t % 70 == 0:
					sl.append(Transform3D(Basis(Vector3.UP, _rng.randf() * TAU).scaled(Vector3.ONE * _rng.randf_range(0.7, 1.5)), Vector3(p.x, y - 0.1, p.y)))
			# (Transforms are relative to the square's centre: the draw distance is measured from there.)
			var c := Vector3(cx + 12.0, 0, cz + 12.0)
			for part: Array in [["Grass", tufts, gl, 62.0, false, blades], ["Flowers", flower_mesh, fl, 55.0, false, null], ["Shrubs", shrub_mesh, sl, 130.0, true, null]]:
				var list: Array[Transform3D] = part[2]
				for i: int in list.size():
					list[i].origin -= c
				var before: int = get_child_count()
				_multi("%s_%d_%d" % [part[0], cx, cz], part[1], list, part[3], part[4], part[5])
				if get_child_count() > before:
					(get_child(-1) as Node3D).position = c


# --- Life ------------------------------------------------------------------------------------------

func _build_street_life() -> void:
	var n: int = road.size()
	for i: int in range(8, n, 44):
		var s: float = 1.0 if (i / 44) % 2 == 0 else -1.0
		var p: Vector3 = road_point(i, s * (LANE + 0.5), KERB)
		var to_road: Vector3 = -right(i) * s
		_add("res://prefabs/props/street_lamp.tscn", p, atan2(-to_road.x, -to_road.z))
	for a: Array in [[-24.0, 30.0, 1.0], [30.0, 32.5, 1.0], [-45.0, -31.0, 1.0], [46.0, -16.0, 1.0]]:
		var i: int = nearest_i(a[0], a[1]) + 9
		var p: Vector3 = road_point(i, float(a[2]) * (EDGE - 0.45), KERB)
		var d: Vector3 = -right(i) * float(a[2])
		_add("res://prefabs/props/bench.tscn", p, atan2(d.x, d.z))
		_add("res://prefabs/props/trash_can.tscn", road_point(i + 5, float(a[2]) * (EDGE - 0.45), KERB))
	for k: int in 16:
		walkers.append({"node": _person(k), "at": _rng.randf() * n, "dir": 1.0 if k % 2 == 0 else -1.0, "off": (1.0 if k % 4 < 2 else -1.0) * _rng.randf_range(LANE + 0.9, EDGE - 0.75), "v": _rng.randf_range(1.15, 1.5)})
	# People standing and talking on the square + the jetty.
	var y: float = SQUARE_Y + 0.12
	for s: Array in [[-24.0, 0.6, -23.0, 0.9], [-15.0, 6.6, -14.2, 7.2], [2.2, 74.0, 2.6, 78.0], [-18.6, 8.8, -20.5, 4.0]]:
		var h: float = y if float(s[1]) < 20.0 else 1.25
		for e: int in 2:
			if e == 1 and (s[0] == 2.2 or s[0] == -18.6):
				continue
			var who: Node3D = _person(20 + int(s[1]) + e, "Idle")
			var me := Vector3(s[e * 2], h, s[e * 2 + 1])
			var other := Vector3(s[2 - e * 2], h, s[3 - e * 2])
			who.position = me
			who.rotation.y = atan2(other.x - me.x, other.z - me.z)


## A person (visual only, model faces +Z), animation "Walk" or "Idle".
func _person(k: int, anim: String = "Walk") -> Node3D:
	var v: Dictionary = Pedestrian.VARIANTS[posmod(k * 5 + 3, 7)]
	var model := (load(Pedestrian.MODEL_DIR % v["model"]) as PackedScene).instantiate() as Node3D
	model.scale = Vector3.ONE * float(v["scale"])
	add_child(model)
	for m: Node in model.find_children("*", "MeshInstance3D", true, false):
		var mi := m as MeshInstance3D
		mi.visibility_range_end = 90.0
		for s: int in mi.mesh.get_surface_count():
			var mat := mi.mesh.surface_get_material(s) as BaseMaterial3D
			if mat:
				mat = mat.duplicate() as BaseMaterial3D
				mat.metallic = 0.0
				mat.roughness = 0.9
				mat.diffuse_mode = BaseMaterial3D.DIFFUSE_LAMBERT_WRAP
				if posmod(s + k, 3) == 0:
					mat.albedo_color = mat.albedo_color.lerp(Color.from_hsv(fposmod(k * 0.37, 1.0), 0.45, 0.8), 0.35)
				mi.set_surface_override_material(s, mat)
	var ap := model.find_children("*", "AnimationPlayer", true, false)[0] as AnimationPlayer
	for a: String in ap.get_animation_list():
		if a.get_slice("|", a.get_slice_count("|") - 1) == anim:
			ap.get_animation(a).loop_mode = Animation.LOOP_LINEAR
			ap.play(a)
			ap.advance(k * 0.31)
			break
	return model


var _t: float = 0.0


func _process(delta: float) -> void:
	_t += delta
	var n: int = road.size()
	for w: Dictionary in walkers:
		w["at"] = fposmod(float(w["at"]) + float(w["dir"]) * float(w["v"]) * delta / STEP, n)
		var i: int = int(w["at"])
		var f: float = float(w["at"]) - i
		var node: Node3D = w["node"]
		node.position = road_point(i, w["off"], KERB).lerp(road_point(i + 1, w["off"], KERB), f)
		var d: Vector3 = (road[(i + 2) % n] - road[posmod(i - 2, n)]) * float(w["dir"])
		node.rotation.y = atan2(d.x, d.z)
	for b: MeshInstance3D in _boats:
		b.position.y = 0.06 * sin(_t * 1.1 + float(b.get_meta(&"bob")))
		b.rotation.z = 0.035 * sin(_t * 0.9 + float(b.get_meta(&"bob")))
	if _beam:
		_beam.rotation.y = _t * 0.7


## The two driving lines (right-hand traffic), world coordinates, for Traffic.
func lanes() -> Array[TrafficRoute]:
	var out: Array[TrafficRoute] = []
	for s: float in [1.75, -1.75]:
		var pts := PackedVector3Array()
		for i: int in range(0, road.size(), 2):
			pts.append(ORIGIN + road_point(i if s > 0.0 else road.size() - 2 - i, s))
		out.append(TrafficRoute.from_points(pts))
	return out
