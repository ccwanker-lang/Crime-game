class_name VillaLife
extends Node
## Villa district prep (session B, 2026-12-23, user: "A maakt een rijke villawijk"): life in the rich quarter.
## Node World/VillaLife, made by Zones._on_world on every peer; NPC logic on the host, parked cars local on every peer.
## Where (first that exists): A's markers (see MARKERS below / B.md); else A's Bayview (map revision 108: its
## `VillaGate*` SlidingGates, `VillaCar*` driveway cars and VillaClassic / VillaModern houses - `_from_bayview`);
## else the biggest cluster of `Villa*` buildings (the old Garden Row villas).
## - Zone &"villas" (`in_district`, Zones.zone_at): rich residents' deals pay Zones.PRICE[&"villas"].
## - Rich residents (CityWalker RICH, suits / dresses) stroll (one with a dog) and chat at their gates; joggers in the
##   morning and evening; gardeners (green, bucket hat) trim the hedges / rake the lawns by day; security in dark
##   suits at the gates (they send loiterers on and call the police on a drawn gun).
## - Expensive cars: luxury cars (ProcCar LIMO / SPORTS / SUV, luxury paint) parked on the driveways (local, every
##   peer) and LUXURY_TRAFFIC of them in the traffic on the routes through the district (host, once a player comes).
## - Rich customers (Products.pick_rich_product): they pay a lot but ONLY take the top quality; no premium made = no
##   texts from them.
## - Higher risk: OFFICERS foot officers patrol the district + one more patrol car on its route; every shot fired in
##   the district gets the police called (1 star at least), a kill there means 2 stars (WantedConfig.assault_stars).
##
## MARKERS (A, optional; all found by name anywhere in the World):
##   VillaDistrict*  Node3D, meta "size" = Vector2(x extent, z extent) round it: the zone (several allowed).
##   VillaGuard*     Marker3D: a security guard, -Z = where he looks (the street). (Not "VillaGate": A's gates.)
##   VillaDriveway*  Marker3D: a parked expensive car, -Z = the car's front.
##   VillaGarden*    Marker3D: a gardener's work spot, -Z = towards the hedge / bed; meta "task" = "hedge" | "lawn".
##   VillaJog1..n    Marker3D: the jog / stroll loop in order (closed, straight clear legs).
##   VillaPatrol1..n Marker3D: where the foot officers patrol (their centre is the beat's home).
##   VillaChat*      Marker3D: two residents chat here (-Z = the way they face, they stand side by side).

const SIM_RANGE: float = 60.0  # (m outside the district's edge: the people are there before you can see them)
const SIM_KEEP: float = 85.0  # (and they stay until you are this far out: no flicker on the edge)
const TICK: float = 1.0
const SPAWN_PER_TICK: int = 2
const MAX_GATES: int = 3
const MAX_GARDENERS: int = 3
const JOGGERS: int = 2
const STROLLERS: int = 2
const OFFICERS: int = 2
const LUXURY_TRAFFIC: int = 3
const CUSTOMER_EVERY: Vector2 = Vector2(60.0, 150.0)
## Rich models: business man, grey suit, dress, green dress; joggers; staff (overalls / uniform take the colours).
const RICH_VARIANTS: Array[int] = [8, 2, 6, 12]
const JOG_VARIANTS: Array[int] = [4, 7, 13]
const STAFF_VARIANTS: Array[int] = [7, 0, 1]
const JOG_HOURS: Array[Vector2] = [Vector2(6.5, 10.5), Vector2(17.0, 21.0)]
const STROLL_HOURS: Vector2 = Vector2(9.0, 20.0)
const CHAT_HOURS: Vector2 = Vector2(10.0, 19.0)
const GARDEN_HOURS: Vector2 = Vector2(8.0, 17.0)
const LOITER_TIME: float = 6.0
const LOITER_RANGE: float = 6.0
const GUN_RANGE: float = 15.0
## Someone whose hours are over leaves when nobody looks, at the latest after this many seconds.
const OFF_GRACE: float = 90.0

static var current: VillaLife = null
## The district's zone rects (static: Zones.zone_at is static too). Empty = no rich quarter on this map.
static var rects: Array[Rect2] = []
## Tests: active without a player near, hours from `force_hours` (-1 = DayNight).
static var force: bool = false
static var force_hours: float = -1.0

## Every peer: the places (global). {"gates", "driveways", "gardens", "loop", "patrol", "chats": [{pos, yaw, task}]
## / [Vector3], "from_markers": bool, "centre": Vector3}
var spots: Dictionary = {}
## Host: key -> {"npc", "kind", ...}
var people: Dictionary = {}
var customers: int = 0
var police_calls: int = 0
var warnings: int = 0
var luxury_cars: Array[Node] = []
var patrol_car: Node = null
var parked: Array[Node3D] = []
var _t: float = 0.0
var _next_customer: float = 0.0
var _traffic_done: bool = false
var _loiter: Dictionary = {}   # "<key>|<player>" -> seconds near
var _warned: Dictionary = {}   # player -> time (s)
var _called: Dictionary = {}   # player -> time (s)
var _last_shot_seen: Dictionary = {}  # player -> host_last_shot already handled


static func attach(world: Node) -> void:
	rects.clear()
	if world == null or world.get_node_or_null(^"VillaLife") or "--no-villa-life" in OS.get_cmdline_user_args():
		return
	var c := VillaLife.new()
	c.name = "VillaLife"
	world.add_child(c)
	c.setup()


static func in_district(pos: Vector3) -> bool:
	for r: Rect2 in rects:
		if r.has_point(Vector2(pos.x, pos.z)):
			return true
	return false


func _ready() -> void:
	current = self
	add_to_group(&"kill_hooks")


func _exit_tree() -> void:
	if current == self:
		current = null
		rects.clear()


func _is_host() -> bool:
	return multiplayer.multiplayer_peer == null or multiplayer.is_server()


func _now() -> float:
	return Time.get_ticks_msec() / 1000.0


func _hours() -> float:
	if force_hours >= 0.0:
		return force_hours
	var dn := get_tree().get_first_node_in_group(&"day_night") as DayNight
	return dn.hours if dn else 12.0


static func _in(w: Vector2, h: float) -> bool:
	return h >= w.x and h < w.y


static func _yaw_to(d: Vector3) -> float:
	return atan2(-d.x, -d.z)


# --- Places (every peer, the same on all of them) --------------------------------------------------

func setup() -> void:
	var world := get_parent() as Node3D
	var found: Dictionary = {}
	var stack: Array[Node] = [world]
	while not stack.is_empty():
		var n: Node = stack.pop_back()
		var nm: String = String(n.name)
		if nm.begins_with("Villa") or nm.begins_with("Driveway"):
			(found.get_or_add(_prefix(nm), []) as Array).append(n)
		stack.append_array(n.get_children())
	spots = {"gates": [], "driveways": [], "gardens": [], "loop": [], "patrol": [], "chats": [], "from_markers": false, "nav": true, "source": "villas",
			"centre": Vector3.ZERO}
	for d: Node in found.get("VillaDistrict", []):
		if d is Node3D and d.has_meta(&"size"):
			var size: Vector2 = d.get_meta(&"size")
			var c: Vector3 = (d as Node3D).global_position
			rects.append(Rect2(c.x - size.x / 2.0, c.z - size.y / 2.0, size.x, size.y))
	if not rects.is_empty():
		spots["from_markers"] = true
		spots["source"] = "markers"
		# A navmesh only under World/NavRegion (A's Bayview sits under City: straight walks, cops walk the beat).
		var nav_region: Node = world.get_node_or_null(^"NavRegion")
		var district: Node = (found["VillaDistrict"] as Array)[0]
		spots["nav"] = nav_region != null and nav_region.is_ancestor_of(district)
		_from_markers(found)
	elif not _auto_gates(found).is_empty() and not (found.get("VillaCar", []) as Array).is_empty():
		spots["source"] = "bayview"
		spots["nav"] = false
		_from_bayview(found)
	else:
		_from_villas(found)
	if rects.is_empty():
		print("[VillaLife] no villa district on this map")
		return
	var r: Rect2 = rects[0]
	spots["centre"] = Vector3(r.get_center().x, 0.1, r.get_center().y)
	_park_cars()
	print("[VillaLife] district %s (%s): %d gates, %d driveways (%d cars parked), %d garden spots, loop %d points, %d chat spots" % [
			rects, {"markers": "A's markers", "bayview": "A's Bayview"}.get(spots["source"], "fallback: the Villa* cluster"), spots["gates"].size(),
			spots["driveways"].size(), parked.size(), spots["gardens"].size(), spots["loop"].size(), spots["chats"].size()])


static func _prefix(nm: String) -> String:
	for p: String in ["VillaDistrict", "VillaGuard", "VillaGate", "VillaAutoGate", "VillaDriveway", "VillaGarden", "VillaJog",
			"VillaPatrol", "VillaChat", "VillaCar", "VillaClassic", "VillaModern", "DrivewayCar", "Driveway"]:
		if nm.begins_with(p):
			return p
	return "Villa"


static func _spot(n: Node3D) -> Dictionary:
	return {"pos": n.global_position, "yaw": n.global_rotation.y, "task": str(n.get_meta(&"task", "hedge"))}


static func _numbered(list: Array, prefix: String) -> Array[Vector3]:
	var sorted: Array = list.duplicate()
	sorted.sort_custom(func(a: Node, b: Node) -> bool:
		return String(a.name).trim_prefix(prefix).to_int() < String(b.name).trim_prefix(prefix).to_int())
	var out: Array[Vector3] = []
	for n: Node in sorted:
		if n is Node3D:
			out.append((n as Node3D).global_position)
	return out


func _from_markers(found: Dictionary) -> void:
	# (Security posts: `VillaGuard*`, or A's `VillaGate*` Marker3Ds - A's sliding gates are VillaAutoGate*.)
	for kind: Array in [["VillaGuard", "gates"], ["VillaGate", "gates"], ["VillaDriveway", "driveways"],
			["VillaGarden", "gardens"], ["VillaChat", "chats"]]:
		var list: Array = (found.get(kind[0], []) as Array).duplicate()
		list.sort_custom(func(a: Node, b: Node) -> bool: return String(a.name).naturalnocasecmp_to(String(b.name)) < 0)
		for n: Node in list:
			if n is Marker3D:
				(spots[kind[1]] as Array).append(_spot(n as Node3D))
	# The jog loop + the beat are closed rounds (B.md): walk them round, in short legs.
	spots["closed"] = true
	spots["loop"] = _legs(_numbered(found.get("VillaJog", []), "VillaJog"), true)
	spots["patrol"] = _legs(_numbered(found.get("VillaPatrol", []), "VillaPatrol"), true)


## `pts` with extra points so no leg is longer than LEG (straight walks are checked per leg; a corner a player sees
## never has to be skipped by putting someone there).
const LEG: float = 25.0


static func _legs(pts: Array[Vector3], closed: bool) -> Array[Vector3]:
	var out: Array[Vector3] = []
	var n: int = pts.size()
	for i: int in n:
		out.append(pts[i])
		if i == n - 1 and not closed:
			break
		var a: Vector3 = pts[i]
		var b: Vector3 = pts[(i + 1) % n]
		var parts: int = ceili(a.distance_to(b) / LEG)
		for k: int in range(1, parts):
			out.append(a.lerp(b, float(k) / parts))
	return out


## A's sliding gates in Bayview (`VillaAutoGate*`; before map revision 109 they were the non-marker `VillaGate*`).
static func _auto_gates(found: Dictionary) -> Array:
	var out: Array = []
	for k: String in ["VillaAutoGate", "VillaGate"]:
		for n: Node in found.get(k, []):
			if n is Node3D and not (n is Marker3D):
				out.append(n)
	return out


## A's Bayview (map revision 108): one lot per `VillaGate*` (a SlidingGate in the front hedge) with its `VillaCar*`
## (a DisplayCar on the drive, 6 m inside) and a VillaClassic / VillaModern house. No navmesh there (under City):
## everyone walks straight lines or is put on the spot unseen. The loop = the pavement in front of the longest row
## of gates (the north side of Bayview Lane).
func _from_bayview(found: Dictionary) -> void:
	var houses: Array[Node3D] = []
	for k: String in ["VillaClassic", "VillaModern"]:
		for n: Node in found.get(k, []):
			if n is Node3D:
				houses.append(n as Node3D)
	var cars: Array[Node3D] = []
	for n: Node in found.get("VillaCar", []):
		if n is Node3D:
			cars.append(n as Node3D)
	var box := Rect2()
	var first: bool = true
	var rows: Dictionary = {}  # "out dir|line" -> [pave points]
	var i: int = 0
	var gates: Array = _auto_gates(found)
	gates.sort_custom(func(a: Node, b: Node) -> bool: return String(a.name).naturalnocasecmp_to(String(b.name)) < 0)
	for g: Node in gates:
		if not (g is Node3D):
			continue
		var gate: Vector3 = (g as Node3D).global_position
		var car: Node3D = _nearest(cars, gate)
		if car == null or car.global_position.distance_to(gate) > 12.0:
			continue
		var out: Vector3 = gate - car.global_position
		out.y = 0.0
		out = out.normalized()
		var along := Vector3(-out.z, 0, out.x)
		var house: Node3D = _nearest(houses, car.global_position)
		var side: float = 1.0
		if house:
			side = signf((house.global_position - gate).dot(along))
			if side == 0.0:
				side = 1.0
		var face: float = _yaw_to(out)
		for p: Vector3 in [gate, car.global_position] + ([house.global_position] if house else []):
			if first:
				box = Rect2(Vector2(p.x, p.z), Vector2.ZERO)
				first = false
			box = box.expand(Vector2(p.x, p.z))
		# Security on the verge beside the gate (not in the opening), looking at the lane.
		if i % 2 == 0 and (spots["gates"] as Array).size() < MAX_GATES:
			(spots["gates"] as Array).append({"pos": _flat(gate + out * 1.3 - along * side * 3.6), "yaw": face, "task": ""})
		# The gardener: along the inside of the front hedge on the house side, then on the lawn.
		(spots["gardens"] as Array).append({"pos": _flat(gate - out * 1.6 + along * side * 6.5), "yaw": face,
				"task": "hedge"})
		(spots["gardens"] as Array).append({"pos": _flat(gate - out * 6.5 + along * side * 5.0), "yaw": face + PI / 2.0,
				"task": "lawn"})
		# Two neighbours chatting on the verge in front of the 2nd and 4th lot.
		if i == 1 or i == 3:
			(spots["chats"] as Array).append({"pos": _flat(gate + out * 1.6 + along * side * 5.5), "yaw": face + PI,
					"task": ""})
		(spots["driveways"] as Array).append({"pos": car.global_position, "yaw": car.global_rotation.y, "task": "",
				"replace": car})
		var key: String = "%.1f,%.1f|%d" % [out.x, out.z, roundi(gate.dot(out))]
		(rows.get_or_add(key, []) as Array).append(_flat(gate + out * 4.0))
		i += 1
	if first:
		return
	rects.append(box.grow(12.0))
	var best: Array = []
	for k: String in rows:
		if (rows[k] as Array).size() > best.size():
			best = rows[k]
	if best.size() >= 2:
		var dir: Vector3 = ((best[-1] as Vector3) - (best[0] as Vector3))
		dir.y = 0.0
		dir = dir.normalized()
		best.sort_custom(func(a: Vector3, b: Vector3) -> bool: return a.dot(dir) < b.dot(dir))
		var loop: Array[Vector3] = [(best[0] as Vector3) - dir * 6.0]
		for p: Vector3 in best:
			loop.append(p)
		loop.append((best[-1] as Vector3) + dir * 6.0)
		spots["loop"] = loop
		spots["patrol"] = loop.duplicate()


static func _nearest(list: Array[Node3D], to: Vector3) -> Node3D:
	var best: Node3D = null
	var best_d: float = INF
	for n: Node3D in list:
		var d: float = n.global_position.distance_to(to)
		if d < best_d:
			best_d = d
			best = n
	return best


## On the ground (a ray down from 3 m; no navmesh in Bayview).
func _flat(p: Vector3) -> Vector3:
	var w := get_parent() as Node3D
	if w == null or not w.is_inside_tree():
		return p
	var q := PhysicsRayQueryParameters3D.create(p + Vector3.UP * 3.0, p + Vector3.DOWN * 3.0, 1)
	var hit: Dictionary = w.get_world_3d().direct_space_state.intersect_ray(q)
	return Vector3(p.x, (hit["position"] as Vector3).y + 0.05, p.z) if not hit.is_empty() else Vector3(p.x, 0.15, p.z)


## Today's map: the biggest cluster of Villa* buildings (within 22 m of each other) is the rich quarter.
func _from_villas(found: Dictionary) -> void:
	var villas: Array[Node3D] = []
	for n: Node in found.get("Villa", []):
		if n is Building and (n as Building).is_visible_in_tree():
			villas.append(n as Node3D)
	if villas.is_empty():
		return
	var best: Array[Node3D] = []
	var left: Array[Node3D] = villas.duplicate()
	while not left.is_empty():
		var group: Array[Node3D] = [left.pop_back()]
		var grew: bool = true
		while grew:
			grew = false
			for v: Node3D in left.duplicate():
				for g: Node3D in group:
					if Vector2(v.global_position.x - g.global_position.x, v.global_position.z - g.global_position.z).length() < 22.0:
						group.append(v)
						left.erase(v)
						grew = true
						break
		if group.size() > best.size():
			best = group
	var box := Rect2(Vector2(best[0].global_position.x, best[0].global_position.z), Vector2.ZERO)
	for v: Node3D in best:
		box = box.expand(Vector2(v.global_position.x, v.global_position.z))
	rects.append(box.grow(14.0))
	var map: RID = get_parent().get_world_3d().navigation_map if get_parent() is Node3D else RID()
	var drives: Array = found.get("Driveway", [])
	var covered: Array = found.get("DrivewayCar", [])
	var pave: Array[Vector3] = []
	var along: Vector3 = Vector3.RIGHT
	for i: int in best.size():
		var b: Node3D = best[i]
		var front: Vector3 = b.global_position
		var out: Vector3 = b.global_basis.z
		out.y = 0.0
		out = out.normalized()
		along = Vector3(-out.z, 0, out.x)
		var face: float = _yaw_to(out)
		pave.append(_snap(map, front + out * 4.2))
		# Which side is the driveway on? The gardener works on the other side.
		var side: float = 1.0
		for d: Node in drives:
			if d is Node3D and (d as Node3D).global_position.distance_to(front) < 9.0:
				side = -signf((((d as Node3D).global_position - front)).dot(along))
				var dpos: Vector3 = (d as Node3D).global_position
				var taken: bool = false
				for c: Node in covered:
					if c is Node3D and (c as Node3D).global_position.distance_to(dpos) < 3.5:
						taken = true
				if not taken:
					(spots["driveways"] as Array).append({"pos": Vector3(dpos.x, 0.04, dpos.z), "yaw": face, "task": ""})
				break
		if i % 2 == 0 and (spots["gates"] as Array).size() < MAX_GATES:
			(spots["gates"] as Array).append({"pos": _snap(map, front + out * 2.3 - along * side * 1.2), "yaw": face, "task": ""})
		(spots["gardens"] as Array).append({"pos": _snap(map, front + out * 1.4 + along * side * 3.0), "yaw": face,
				"task": "hedge" if i % 2 == 0 else "lawn"})
		if i == 1 or i == 2:
			(spots["chats"] as Array).append({"pos": _snap(map, front + out * 3.2 + along * side * 1.5), "yaw": face + PI,
					"task": ""})
	pave.sort_custom(func(a: Vector3, b: Vector3) -> bool: return a.dot(along) < b.dot(along))
	var loop: Array[Vector3] = [_snap(map, pave[0] - along * 6.0)]
	loop.append_array(pave)
	loop.append(_snap(map, pave[-1] + along * 6.0))
	spots["loop"] = loop
	spots["patrol"] = loop.duplicate()


func _snap(map: RID, p: Vector3) -> Vector3:
	if not map.is_valid() or NavigationServer3D.map_get_iteration_id(map) == 0:
		return p
	var q: Vector3 = NavigationServer3D.map_get_closest_point(map, p)
	return q if Vector2(q.x - p.x, q.z - p.z).length() < 1.5 else p


## Every peer: an expensive car on every free driveway (static, layer 2 like the traffic cars; no process).
func _park_cars() -> void:
	var i: int = 0  # (headless: only the bodies - the host's NPCs walk round them)
	for d: Dictionary in spots["driveways"]:
		var kind: int = ProcCar.LUXURY_KINDS[i % ProcCar.LUXURY_KINDS.size()]
		var old: Variant = d.get("replace")
		if is_instance_valid(old):
			(old as Node).queue_free()  # (A's everyday DisplayCar on a Bayview drive -> an expensive one)
		var rng := RandomNumberGenerator.new()
		rng.seed = hash(str(d["pos"]))
		var car := StaticBody3D.new()
		car.name = "ParkedLuxury%d" % i
		car.collision_layer = 2
		car.collision_mask = 0
		add_child(car)
		car.global_position = d["pos"]
		car.global_rotation.y = float(d["yaw"])
		if DisplayServer.get_name() != "headless":
			var body: MeshInstance3D = ProcCar.build(car, kind, ProcCar.paint_for(kind, rng))
			body.visibility_range_end = 140.0
		var size: Vector3 = ProcCar.collision_size(kind)
		var shape := CollisionShape3D.new()
		var box := BoxShape3D.new()
		box.size = size
		shape.shape = box
		shape.position.y = size.y / 2.0 + 0.25
		car.add_child(shape)
		car.set_meta(&"kind", kind)
		parked.append(car)
		i += 1


# --- Host: the people ----------------------------------------------------------------------------

## Who lives / works here (keys + kind + hours); counts scale with the quality level's crowd share.
func plan() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var crowd: float = minf(1.0, float(QualityProfile.value("crowd")))
	var gates: Array = spots.get("gates", [])
	for i: int in mini(MAX_GATES, gates.size()):
		out.append({"key": "security_%d" % i, "kind": "security", "post": gates[i]})
	var gardens: Array = spots.get("gardens", [])
	var gn: int = mini(MAX_GARDENERS, ceili(gardens.size() / 2.0))
	for i: int in gn:
		var mine: Array = []
		for k: int in range(i, gardens.size(), gn):
			mine.append(gardens[k])
		out.append({"key": "gardener_%d" % i, "kind": "gardener", "spots": mine})
	if (spots.get("loop", []) as Array).size() >= 2:
		for i: int in maxi(1, roundi(JOGGERS * crowd)):
			out.append({"key": "jogger_%d" % i, "kind": "jogger"})
		for i: int in maxi(1, roundi(STROLLERS * crowd)):
			out.append({"key": "stroller_%d" % i, "kind": "stroller", "dog": i == 0})
	var chats: Array = spots.get("chats", [])
	if not chats.is_empty():
		for k: int in 2:
			out.append({"key": "chat_%d" % k, "kind": "chat", "spot": chats[0], "side": k})
	for i: int in OFFICERS:
		out.append({"key": "cop_%d" % i, "kind": "cop"})
	return out


func on_duty(e: Dictionary, h: float) -> bool:
	match str(e["kind"]):
		"gardener":
			return _in(GARDEN_HOURS, h)
		"jogger":
			return _in(JOG_HOURS[0], h) or _in(JOG_HOURS[1], h)
		"stroller":
			return _in(STROLL_HOURS, h)
		"chat":
			return _in(CHAT_HOURS, h)
	return true  # (security + police: round the clock)


## Is `pos` in the district or at most `margin` m outside its edge?
static func in_reach(pos: Vector3, margin: float) -> bool:
	for r: Rect2 in rects:
		if r.grow(margin).has_point(Vector2(pos.x, pos.z)):
			return true
	return false


var _active: bool = false


func _process(delta: float) -> void:
	if rects.is_empty() or not _is_host() or not (Zones.npcs_on or force):
		return
	_t -= delta
	if _t > 0.0:
		return
	_t = TICK
	var near: bool = force
	for p: Node in get_tree().get_nodes_in_group(&"players"):
		near = near or in_reach((p as Node3D).global_position, SIM_KEEP if _active else SIM_RANGE)
	_active = near
	_watch_shots()
	if not near:
		_clear()
		return
	if not _traffic_done:
		_traffic_done = true
		_extra_traffic()
	var h: float = _hours()
	var spawns: int = SPAWN_PER_TICK
	for e: Dictionary in plan():
		var key: String = e["key"]
		var r: Dictionary = people.get(key, {})
		var npc := r.get("npc") as Pedestrian if is_instance_valid(r.get("npc")) else null
		var duty: bool = on_duty(e, h)
		if npc == null:
			if r.get("npc") != null:
				people.erase(key)
			if duty and spawns > 0 and _now() >= float(r.get("back", 0.0)):
				spawns -= 1
				_spawn(e)
			continue
		if npc.dead:
			people[key] = {"back": _now() + 120.0}
			continue
		if not duty and npc.wants <= 0:
			# Off duty / home: gone once nobody sees it (at the latest after OFF_GRACE s).
			var off: float = float(r.get_or_add("off_since", _now()))
			if not _seen(npc.global_position) or _now() - off > OFF_GRACE:
				npc.queue_free()
				people.erase(key)
				continue
		else:
			r.erase("off_since")
		if npc.lod == Pedestrian.Lod.ASLEEP and str(e["kind"]) != "cop":
			continue
		_step(key, e, r, npc)
	_customer_tick()


func _clear() -> void:
	for k: String in people.keys():
		var npc: Variant = people[k].get("npc")
		if is_instance_valid(npc):
			if (npc as Pedestrian).wants > 0:
				continue  # (a customer waiting for the player: stays ours, goes once the deal is over)
			(npc as Node).queue_free()
		people.erase(k)
	_loiter.clear()


func _spawn(e: Dictionary) -> void:
	var key: String = e["key"]
	var loop: Array = spots.get("loop", [])
	var npc: Pedestrian = null
	var first: int = 0  # (the loop point they start on: walk on from there)
	match str(e["kind"]):
		"security":
			var post: Dictionary = e["post"]
			npc = Zones.add_resident(post["pos"] + Vector3.UP * 0.1, post["yaw"], &"villas", STAFF_VARIANTS[hash(key) % 2],
					CityWalker.Role.SECURITY)
		"gardener":
			var sp: Dictionary = (e["spots"] as Array)[0]
			npc = Zones.add_resident(sp["pos"] + Vector3.UP * 0.1, sp["yaw"], &"villas",
					STAFF_VARIANTS[absi(hash(key)) % STAFF_VARIANTS.size()], CityWalker.Role.GARDENER)
		"jogger":
			first = absi(hash(key)) % loop.size()
			var at: Vector3 = loop[first]
			npc = Zones.add_resident(at + Vector3.UP * 0.1, 0.0, &"villas",
					JOG_VARIANTS[absi(hash(key)) % JOG_VARIANTS.size()], CityWalker.Role.JOGGER)
		"stroller":
			first = (absi(hash(key)) + loop.size() / 2) % loop.size()
			var at2: Vector3 = loop[first]
			npc = Zones.add_resident(at2 + Vector3.UP * 0.1, 0.0, &"villas",
					RICH_VARIANTS[absi(hash(key)) % RICH_VARIANTS.size()],
					CityWalker.Role.DOG if e.get("dog", false) else CityWalker.Role.RICH)
		"chat":
			var c: Dictionary = e["spot"]
			npc = Zones.add_resident(_chat_pos(c, int(e["side"])) + Vector3.UP * 0.1, c["yaw"], &"villas",
					RICH_VARIANTS[(int(e["side"]) * 2 + 1) % RICH_VARIANTS.size()], CityWalker.Role.RICH)
		"cop":
			var world: Node = get_parent()
			var patrol: Array = spots.get("patrol", [])
			var home: Vector3 = spots["centre"]
			if not patrol.is_empty():
				home = Vector3.ZERO
				for p: Vector3 in patrol:
					home += p
				home /= float(patrol.size())
			first = (key.get_slice("_", 1).to_int() * patrol.size() / 2) % patrol.size() if not patrol.is_empty() else 0
			var start: Vector3 = patrol[first] if not patrol.is_empty() else home
			if world and world.has_method(&"add_officer"):
				npc = world.call(&"add_officer", start + Vector3.UP * 0.1, home) as Pedestrian
	if npc == null:
		return
	npc.set_meta(&"villa", key)
	people[key] = {"npc": npc, "kind": e["kind"], "i": first, "dir": 1, "until": _now() + randf_range(60.0, 180.0)}


func _chat_pos(c: Dictionary, side: int) -> Vector3:
	var yaw: float = float(c["yaw"])
	var right := Vector3(cos(yaw), 0, -sin(yaw))
	return (c["pos"] as Vector3) + right * (0.55 if side == 0 else -0.55)


func _step(key: String, e: Dictionary, r: Dictionary, npc: Pedestrian) -> void:
	if npc.is_fleeing() or npc.wants > 0:
		return
	if npc._moving:
		if _now() > float(r.get("eta", INF)):  # (a move that never ends: stop, put there when nobody looks)
			npc._finish_move(false)
			if not _seen(r.get("to", npc.global_position)):
				_put(npc, r["to"])
		return
	var cw := npc as CityWalker
	match str(e["kind"]):
		"security":
			var post: Dictionary = e["post"]
			if _hold(npc, r, post["pos"], post["yaw"]):
				_guard(key, cw, post)
		"gardener":
			var mine: Array = e["spots"]
			var sp: Dictionary = mine[int(r["i"]) % mine.size()]
			var tool: int = CityWalker.CARRY_SHEARS if sp["task"] == "hedge" else CityWalker.CARRY_RAKE
			if cw and cw.carry != tool:
				cw.carry = tool
			if _hold(npc, r, sp["pos"], sp["yaw"]) and _now() > float(r["until"]) and mine.size() > 1:
				r["i"] = int(r["i"]) + 1
				r["until"] = _now() + randf_range(120.0, 260.0)
		"jogger":
			_loop_step(npc, r, Pedestrian.Anim.RUN, 0.0)
		"stroller":
			_loop_step(npc, r, Pedestrian.Anim.WALK, randf_range(4.0, 12.0))
		"chat":
			var c: Dictionary = e["spot"]
			if _hold(npc, r, _chat_pos(c, int(e["side"])), float(c["yaw"]) + (0.5 if int(e["side"]) == 0 else -0.5)) \
					and randf() < 0.12:
				npc.anim_state = Pedestrian.Anim.TALK if npc.anim_state != Pedestrian.Anim.TALK else Pedestrian.Anim.IDLE
		"cop":
			# On a navmesh PoliceOfficer._patrol walks the beat by itself; without one (Bayview) they walk the loop.
			var cop := npc as PoliceOfficer
			if cop and cop.target == null and not cop.is_busy() and not spots.get("nav", true):
				_loop_step(npc, r, Pedestrian.Anim.WALK, randf_range(6.0, 15.0), "patrol")


## Stand at `pos` facing `yaw` (walk there first). True once there.
func _hold(npc: Pedestrian, r: Dictionary, pos: Vector3, yaw: float) -> bool:
	if Vector2(npc.global_position.x - pos.x, npc.global_position.z - pos.z).length() > 1.0:
		_move(npc, r, pos, Pedestrian.Anim.WALK)
		return false
	if absf(angle_difference(npc.rotation.y, yaw)) > 0.1:
		npc.rotation.y = yaw
		npc.net_yaw = yaw
	return true


## Back and forth along the loop (joggers run, strollers walk and stop now and then).
## A closed round (A's markers) is walked round; an open one (the fallbacks) back and forth.
func _loop_step(npc: Pedestrian, r: Dictionary, anim: int, pause: float, which: String = "loop") -> void:
	var loop: Array = spots.get(which, [])
	if loop.size() < 2:
		return
	if _now() < float(r.get("wait", 0.0)):
		return
	var i: int = clampi(int(r["i"]), 0, loop.size() - 1)
	var to: Vector3 = loop[i]
	if Vector2(npc.global_position.x - to.x, npc.global_position.z - to.z).length() < 1.2:
		if spots.get("closed", false):
			var nxt: int = (i + 1) % loop.size()
			if nxt == 0 and pause > 0.0:
				r["wait"] = _now() + pause  # (once round: a short stop)
				npc.anim_state = Pedestrian.Anim.IDLE
				r["i"] = nxt
				return
			r["i"] = nxt
			_move(npc, r, loop[nxt], anim)
			return
		if i == 0 or i == loop.size() - 1:
			r["dir"] = 1 if i == 0 else -1  # (turn round at the ends)
			if pause > 0.0:
				r["wait"] = _now() + pause
				npc.anim_state = Pedestrian.Anim.IDLE
				return
		r["i"] = clampi(i + int(r["dir"]), 0, loop.size() - 1)
		to = loop[int(r["i"])]
	_move(npc, r, to, anim)


## A move that always ends: straight line, else the navmesh, else put there once nobody looks.
func _move(npc: Pedestrian, r: Dictionary, to: Vector3, anim: int) -> void:
	var length: float = npc.global_position.distance_to(to)
	r["to"] = to
	r["eta"] = _now() + length / 1.0 + 5.0
	if npc.lod == Pedestrian.Lod.ASLEEP:
		_put(npc, to)
		return
	if npc.straight_way_clear(to, 120.0):
		npc._go_direct(to, anim)
		return
	var map: RID = npc.get_world_3d().navigation_map
	if NavigationServer3D.map_get_closest_point(map, to).distance_to(to) < 0.8:
		npc._go(to, anim)
		return
	if not _seen(npc.global_position) and not _seen(to):
		_put(npc, to)


func _put(npc: Pedestrian, at: Vector3) -> void:
	npc.global_position = at + Vector3.UP * 0.05
	npc.net_pos = npc.global_position
	npc.velocity = Vector3.ZERO


func _seen(p: Vector3) -> bool:
	for n: Node in get_tree().get_nodes_in_group(&"players"):
		var pl := n as Player
		var d: Vector3 = p - pl.global_position
		if d.length() < 6.0:
			return true
		if d.length() < 60.0 and d.normalized().dot(-pl.global_basis.z) > 0.4:
			return true
	return false


# --- Host: security, police, risk -----------------------------------------------------------------

## A gate guard: someone hanging round the gate is sent on; a drawn gun = he calls the police.
func _guard(key: String, npc: CityWalker, post: Dictionary) -> void:
	for n: Node in get_tree().get_nodes_in_group(&"players"):
		var p := n as Player
		if p == null or p.dead:
			continue
		var d: float = p.global_position.distance_to(npc.global_position)
		var lk: String = "%s|%s" % [key, p.name]
		if p.net_weapon != 0 and d < GUN_RANGE and _now() - float(_called.get(p, -1000.0)) > 30.0 and _sees(npc, p):
			_called[p] = _now()
			police_calls += 1
			p.show_message("Security: \"A gun! Police, now!\"")
			Wanted.report(p, &"heard", npc.global_position)
			npc.anim_state = Pedestrian.Anim.TALK
			continue
		if d < LOITER_RANGE:
			_loiter[lk] = float(_loiter.get(lk, 0.0)) + TICK
			if float(_loiter[lk]) >= LOITER_TIME and _now() - float(_warned.get(p, -1000.0)) > 60.0:
				_warned[p] = _now()
				warnings += 1
				npc.rotation.y = _yaw_to(p.global_position - npc.global_position)
				npc.net_yaw = npc.rotation.y
				npc.anim_state = Pedestrian.Anim.TALK
				p.show_message("Security: \"Residents only. Keep walking.\"")
		else:
			_loiter.erase(lk)
	if npc.anim_state == Pedestrian.Anim.TALK and randf() < 0.3:
		npc.anim_state = Pedestrian.Anim.IDLE
		npc.rotation.y = post["yaw"]
		npc.net_yaw = npc.rotation.y


func _sees(npc: Node3D, p: Node3D) -> bool:
	var q := PhysicsRayQueryParameters3D.create(npc.global_position + Vector3.UP * 1.6, p.global_position + Vector3.UP * 1.2, 1)
	return npc.get_world_3d().direct_space_state.intersect_ray(q).is_empty()


## Every shot fired in the district: the neighbours call the police (at least 1 star).
func _watch_shots() -> void:
	for n: Node in get_tree().get_nodes_in_group(&"players"):
		var p := n as Player
		if p == null or p.dead:
			continue
		var shot: float = p.host_last_shot
		if shot <= float(_last_shot_seen.get(p, -1000.0)):
			continue
		_last_shot_seen[p] = shot
		if _now() - shot < TICK * 2.0 and in_district(p.global_position) and not RangeClub.covers(p.global_position):
			police_calls += 1
			Wanted.report(p, &"heard", p.global_position)


## kill_hooks (Player / PlayerCombat / PlayerCar): a kill in the district = 2 stars at least (higher risk).
func on_kill(killer: Node, victim: Node) -> void:
	if not _is_host() or not (killer is Player) or not (victim is Node3D):
		return
	if in_district((victim as Node3D).global_position):
		police_calls += 1
		Wanted.report(killer as Player, &"assault", (victim as Node3D).global_position)


## Host, once a player comes: expensive cars + one more patrol car on the routes through the district.
func _extra_traffic() -> void:
	var traffic := get_parent().get_node_or_null(^"Traffic") as Traffic
	if traffic == null:
		return
	var through: Array[int] = []
	var area: Rect2 = rects[0].grow(12.0)
	for i: int in traffic.routes.size():
		var route: TrafficRoute = traffic.routes[i]
		var d: float = 0.0
		while d < route.length:
			var pos: Vector3 = route.sample(d)[0]
			if area.has_point(Vector2(pos.x, pos.z)):
				through.append(i)
				break
			d += 8.0
	if through.is_empty():
		print("[VillaLife] no traffic route through the district")
		return
	var n: int = roundi(LUXURY_TRAFFIC * Traffic.count_scale)
	for k: int in n:
		var r: int = through[k % through.size()]
		var car: Car = Traffic.CAR.instantiate()
		car.route_id = r
		car.progress = traffic.routes[r].length * (float(k) / maxf(1.0, n) + 0.13)
		car.kind = ProcCar.LUXURY_KINDS[k % ProcCar.LUXURY_KINDS.size()]
		car.color_seed = randi()
		traffic.add_child(car, true)
		luxury_cars.append(car)
	if Wanted.current == null or Wanted.current.dispatch:
		patrol_car = traffic.spawn_police_car(through[0], traffic.routes[through[0]].length * 0.55)
	print("[VillaLife] %d luxury cars + 1 patrol car on route(s) %s" % [n, through])


# --- Host: rich customers --------------------------------------------------------------------------

func _customer_tick() -> void:
	if _now() < _next_customer:
		return
	_next_customer = _now() + randf_range(CUSTOMER_EVERY.x, CUSTOMER_EVERY.y)
	make_customer()


## A rich resident wants the top quality (or nobody, while the crew has made no premium). Returns them or null.
func make_customer() -> Pedestrian:
	var product: String = Products.pick_rich_product()
	if product == "":
		return null
	var free: Array[Pedestrian] = []
	for r: Dictionary in people.values():
		var npc := r.get("npc") as Pedestrian if is_instance_valid(r.get("npc")) else null
		if npc == null or npc.dead:
			continue
		if npc.wants > 0:
			return null  # (one at a time)
		if npc.can_be_customer() and not npc.is_fleeing():
			free.append(npc)
	if free.is_empty():
		return null
	var npc: Pedestrian = free.pick_random()
	if npc._moving:
		npc._finish_move(false)
	npc.anim_state = Pedestrian.Anim.IDLE
	var bags: int = randi_range(1, 3)
	var item: ItemData = ItemDB.get_item(&"weed_bag")
	var price: int = roundi(bags * item.base_price * randf_range(1.0, 1.25))
	price = Zones.customer_price(npc, Products.price(product, price))
	npc.become_customer(bags, price, Zones.CUSTOMER_TIME, product)
	customers += 1
	print("[VillaLife] rich customer %s wants %d x %s for €%d" % [npc.name, bags, product, price])
	return npc


## Counts for tests / F3.
func status() -> Dictionary:
	var out: Dictionary = {"people": 0, "security": 0, "gardeners": 0, "joggers": 0, "strollers": 0, "chat": 0,
			"cops": 0, "working": 0, "parked": parked.size(), "luxury_cars": 0}
	for r: Dictionary in people.values():
		if not is_instance_valid(r.get("npc")):
			continue
		out["people"] += 1
		match str(r["kind"]):
			"security":
				out["security"] += 1
			"gardener":
				out["gardeners"] += 1
				var cw := r["npc"] as CityWalker
				if cw and cw.carry in [CityWalker.CARRY_SHEARS, CityWalker.CARRY_RAKE] and not cw._moving:
					out["working"] += 1
			"jogger":
				out["joggers"] += 1
			"stroller":
				out["strollers"] += 1
			"chat":
				out["chat"] += 1
			"cop":
				out["cops"] += 1
	for c: Node in luxury_cars:
		if is_instance_valid(c):
			out["luxury_cars"] += 1
	return out
