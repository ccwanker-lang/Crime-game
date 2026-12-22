extends Node
## Map review (user 2026-12-23, big map revision). Two modes:
##   --map-dump   (headless OK): every visible thing's footprint (owner = nearest scripted / instanced ancestor:
##                one rect per building, road tile, tree...) + the traffic routes + properties + markers
##                -> screenshots/map_dump.json, then quits. `python tools/map_plan.py` draws it top-down.
##   --map-review (window, via tools/bg_godot.py ONLY): flies over the whole map and saves
##                screenshots/map_review/air_<x>_<z>.png (straight down, a grid of AIR_CELL m cells over every
##                cell that holds something), obl_<zone>.png (an oblique view per zone) and
##                eye_<route>_<n>.png (eye height along every traffic route, every EYE_STEP m, looking ahead),
##                + the dump. `--review-only=air,obl,eye` limits it, `--review-step=M` changes EYE_STEP.

const OUT: String = "res://screenshots/map_review/"
const DUMP: String = "res://screenshots/map_dump.json"
const AIR_CELL: float = 120.0
const EYE_STEP: float = 70.0
## Zone name -> [camera position, look target] for the oblique views (blueprint numbers in the name).
const ZONES: Array[Array] = [
	["1_prison", Vector3(-110, 70, -330), Vector3(-150, 0, -385)],
	["2_army_base", Vector3(60, 110, -300), Vector3(60, 0, -400)],
	["3_slums", Vector3(-110, 60, -90), Vector3(-150, 0, -120)],
	["4_farm", Vector3(-110, 50, 30), Vector3(-160, 0, 0)],
	["5_docks", Vector3(-130, 55, 50), Vector3(-160, 0, 90)],
	["6_centre", Vector3(-40, 70, 60), Vector3(0, 0, 0)],
	["6b_estate", Vector3(40, 60, -40), Vector3(50, 0, -100)],
	["6c_southfield", Vector3(10, 55, 40), Vector3(40, 0, 85)],
	["7_city", Vector3(0, 120, 120), Vector3(60, 0, 250)],
	["7b_city_south", Vector3(60, 110, 420), Vector3(60, 0, 300)],
	["8_bunker", Vector3(0, 120, -200), Vector3(40, 30, -254)],
	["9_pass", Vector3(-80, 140, -150), Vector3(-130, 20, -260)],
	["east_highway", Vector3(160, 60, 40), Vector3(110, 0, 100)],
]

var hide_nodes: Array[CanvasItem] = []
var _cam: Camera3D


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	await get_tree().create_timer(1.0).timeout
	var loading: Node = get_tree().root.get_node_or_null(^"Loading")
	if loading and bool(loading.get(&"active")):
		loading.call(&"finish")
	_dump()
	if "--map-dump" in OS.get_cmdline_user_args() or DisplayServer.get_name() == "headless":
		get_tree().quit()
		return
	await _review()
	get_tree().quit()


# --- dump -------------------------------------------------------------------------------------------

func _owner_of(n: Node, world: Node) -> Node:
	var o: Node = n.get_parent()
	while o != null and o != world:
		if (o.get_script() != null and (o.get_script() as Script).get_global_name() != &"") or o.scene_file_path != "":
			return o
		o = o.get_parent()
	return n


func _kind(o: Node) -> String:
	var cls: String = ""
	if o.get_script() != null:
		cls = String((o.get_script() as Script).get_global_name())
	var nm: String = (o.name + " " + o.scene_file_path.get_file()).to_lower()
	match cls:
		"Building": return "building"
		"Tower": return "tower"
		"RoadTile": return "road"
		"PavedArea": return "paved"
		"GroundArea": return "ground"
		"GrassField": return "field"
		"ProcTree", "ProcShrub", "Hedge", "ProcBackdrop": return "green"
		"Shack", "Caravan", "JetHangar", "ParkingGarage", "BuildingSite", "Watchtower": return "building"
		"Mountain", "BorderRange": return "mountain"
	if "road" in nm or "lane" in nm or "street" in nm and "prop" not in nm:
		return "road"
	if "sea" in nm or "water" in nm or "pond" in nm:
		return "water"
	if "tree" in nm or "hedge" in nm or "bush" in nm or "shrub" in nm or "backdrop" in nm:
		return "green"
	if "ground" in nm or "grass" in nm or "lawn" in nm:
		return "ground"
	if "house" in nm or "shop" in nm or "barn" in nm or "warehouse" in nm or "hangar" in nm or "barracks" in nm \
			or "prison" in nm or "station" in nm or "garage" in nm or "store" in nm or "farmhouse" in nm:
		return "building"
	return "prop"


func _dump() -> void:
	var world: Node = get_parent()
	var boxes: Dictionary = {}  # owner -> AABB
	for n: Node in world.find_children("*", "GeometryInstance3D", true, false):
		var g := n as GeometryInstance3D
		if g is Label3D or not g.is_visible_in_tree():
			continue
		var bb: AABB = g.get_aabb()
		if bb.size == Vector3.ZERO:
			continue
		var wb: AABB = g.global_transform * bb
		if wb.size.x > 2000.0 or wb.size.z > 2000.0:
			continue
		var o: Node = _owner_of(g, world)
		boxes[o] = (boxes[o] as AABB).merge(wb) if boxes.has(o) else wb
	var items: Array = []
	for o: Node in boxes:
		var b: AABB = boxes[o]
		var path: String = String(world.get_path_to(o))
		items.append({"k": _kind(o), "n": path, "x0": snappedf(b.position.x, 0.1), "z0": snappedf(b.position.z, 0.1),
				"x1": snappedf(b.end.x, 0.1), "z1": snappedf(b.end.z, 0.1), "y0": snappedf(b.position.y, 0.1),
				"y1": snappedf(b.end.y, 0.1)})
	var routes: Array = []
	var traffic := world.get_node_or_null(^"Traffic") as Traffic
	if traffic:
		for r: TrafficRoute in traffic.routes:
			var pts: Array = []
			var d: float = 0.0
			while d < r.length:
				var p: Vector3 = r.pos_at(d)
				pts.append([snappedf(p.x, 0.1), snappedf(p.z, 0.1)])
				d += 4.0
			routes.append(pts)
	var props: Array = []
	for p: Node in get_tree().get_nodes_in_group(&"properties"):
		if p is Node3D:
			props.append({"n": String(p.name), "x": (p as Node3D).global_position.x, "z": (p as Node3D).global_position.z})
	if props.is_empty():
		for p: Node in world.find_children("*", "Property", true, false):
			props.append({"n": String(p.name), "x": (p as Node3D).global_position.x, "z": (p as Node3D).global_position.z})
	var markers: Array = []
	for m: Node in world.find_children("*", "Marker3D", true, false):
		markers.append({"n": String(world.get_path_to(m)), "x": snappedf((m as Node3D).global_position.x, 0.1),
				"z": snappedf((m as Node3D).global_position.z, 0.1)})
	var f := FileAccess.open(DUMP, FileAccess.WRITE)
	f.store_string(JSON.stringify({"items": items, "routes": routes, "properties": props, "markers": markers}))
	f.close()
	print("[MapReview] dump: %d items, %d routes, %d properties, %d markers -> %s" % [items.size(), routes.size(),
			props.size(), markers.size(), ProjectSettings.globalize_path(DUMP)])


# --- review (window) -----------------------------------------------------------------------------------

func _review() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT))
	for c: CanvasItem in hide_nodes:
		c.visible = false
	var dn := get_tree().get_first_node_in_group(&"day_night") as DayNight
	if dn:
		dn.set_hours(12.0)
	var only: String = "air,obl,eye"
	var step: float = EYE_STEP
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("--review-only="):
			only = a.get_slice("=", 1)
		elif a.begins_with("--review-step="):
			step = a.get_slice("=", 1).to_float()
	_cam = Camera3D.new()
	_cam.far = 3000.0
	add_child(_cam)
	_cam.current = true
	var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(DUMP))
	if "air" in only:
		await _air(data)
	if "obl" in only:
		for z: Array in ZONES:
			await _shot("obl_" + String(z[0]), z[1], z[2], 70.0, false)
	if "eye" in only:
		await _eye(step)
	print("[MapReview] done -> %s" % ProjectSettings.globalize_path(OUT))


func _air(data: Dictionary) -> void:
	var used: Dictionary = {}
	for it: Dictionary in data["items"]:
		if it["k"] in ["mountain", "ground"]:
			continue
		var cx: int = floori(((float(it["x0"]) + float(it["x1"])) * 0.5) / AIR_CELL)
		var cz: int = floori(((float(it["z0"]) + float(it["z1"])) * 0.5) / AIR_CELL)
		used[Vector2i(cx, cz)] = true
	var cells: Array = used.keys()
	cells.sort()
	for c: Vector2i in cells:
		var centre := Vector3((c.x + 0.5) * AIR_CELL, 0.0, (c.y + 0.5) * AIR_CELL)
		_cam.projection = Camera3D.PROJECTION_ORTHOGONAL
		_cam.size = AIR_CELL
		await _shot("air_%d_%d" % [int(centre.x), int(centre.z)], centre + Vector3(0, 400, 0.01), centre, 0.0, true)
	_cam.projection = Camera3D.PROJECTION_PERSPECTIVE


func _eye(step: float) -> void:
	var traffic := get_parent().get_node_or_null(^"Traffic") as Traffic
	if traffic == null:
		return
	var done: Array[Vector3] = []
	for ri: int in traffic.routes.size():
		var r: TrafficRoute = traffic.routes[ri]
		var d: float = 0.0
		var n: int = 0
		while d < r.length:
			var p: Vector3 = r.pos_at(d)
			var ahead: Vector3 = r.pos_at(d + 25.0)
			d += step
			var near: bool = false
			for q: Vector3 in done:
				if q.distance_to(p) < step * 0.6:
					near = true
					break
			if near:
				continue  # (the other lane / another route already covered this spot)
			done.append(p)
			# On the kerb side, eye height, looking along the road.
			var side: Vector3 = (ahead - p).cross(Vector3.UP).normalized()
			var eye: Vector3 = p + side * 3.0 + Vector3.UP * 1.7
			await _shot("eye_r%d_%02d" % [ri, n], eye, ahead + Vector3.UP * 1.5, 75.0, false)
			n += 1


func _shot(file: String, pos: Vector3, target: Vector3, fov: float, top: bool) -> void:
	if fov > 0.0:
		_cam.fov = fov
	_cam.global_position = pos
	if top:
		_cam.look_at(target, Vector3(0, 0, -1))
	else:
		_cam.look_at(target)
	for i: int in 20:  # streaming / LOD / grass settle
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	var img: Image = get_viewport().get_texture().get_image()
	img.save_png(ProjectSettings.globalize_path(OUT).path_join(file + ".png"))
