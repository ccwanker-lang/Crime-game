class_name VillaLifeTest
extends RefCounted
## Self-test check "villa_life" (SelfTest._check_villa_life), villa district prep (user 2026-12-23): the rich quarter
## (A's VillaDistrict markers, else the Villa* cluster), its people by day and night, luxury cars, rich customers who
## only take the top quality, security and the higher police risk.


static func run(t: Node, world: Node3D) -> void:
	var tree: SceneTree = t.get_tree()
	var report := func(ok: bool, text: String) -> void: t.call("_report", ok, text)
	var vl: VillaLife = VillaLife.current
	if vl == null or VillaLife.rects.is_empty():
		report.call(false, "villas: no VillaLife / no district found")
		return
	var sp: Dictionary = vl.spots
	var centre: Vector3 = sp["centre"]
	report.call(Zones.zone_at(centre) == &"villas" and Zones.zone_name(centre) == "the villas",
			"the rich quarter is zone 'villas' (%s, %s)" % [VillaLife.rects[0], sp["source"]])
	report.call((sp["gates"] as Array).size() >= 1 and (sp["gardens"] as Array).size() >= 2 and (sp["loop"] as Array).size() >= 3,
			"places: %d gates, %d garden spots, a loop of %d points, %d chat spots" % [(sp["gates"] as Array).size(),
			(sp["gardens"] as Array).size(), (sp["loop"] as Array).size(), (sp["chats"] as Array).size()])
	var lux_parked: bool = not vl.parked.is_empty()
	for c: Node3D in vl.parked:
		lux_parked = lux_parked and ProcCar.is_luxury(int(c.get_meta(&"kind", 0)))
	report.call(lux_parked, "expensive cars on the driveways: %d (saloon / sports car / SUV)" % vl.parked.size())
	var rng_a := RandomNumberGenerator.new()
	rng_a.seed = 77
	var rng_b := RandomNumberGenerator.new()
	rng_b.seed = 77
	report.call(ProcCar.paint_for(ProcCar.Kind.SEDAN, rng_a) == ProcCar.PAINTS[rng_b.randi() % ProcCar.PAINTS.size()]
			and ProcCar.LUXURY_PAINTS.has(ProcCar.paint_for(ProcCar.Kind.LIMO, rng_a)) and ProcCar.COMMON_KINDS == 3,
			"luxury paint only for the luxury kinds; everyday cars keep their colours")

	# The people by day.
	await t.call("_wait_for_navmesh", world)
	var old_q: Variant = GameState.world.get("quality")
	var old_enabled: bool = Wanted.enabled
	VillaLife.force = true
	VillaLife.force_hours = 10.25
	var st: Dictionary = {}
	var t0: int = Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < 45000:
		await tree.create_timer(0.5).timeout
		st = vl.status()
		if st["security"] >= 1 and st["working"] >= 1 and st["joggers"] >= 1 and st["strollers"] >= 1 and st["cops"] >= 2 \
				and st["chat"] == (2 if not (sp["chats"] as Array).is_empty() else 0):
			break
	report.call(st["security"] >= 1 and st["gardeners"] >= 1 and st["joggers"] >= 1 and st["strollers"] >= 1,
			"10:15: %d security, %d gardeners, %d joggers, %d strollers, %d chatting (%.0f s)" % [st["security"],
			st["gardeners"], st["joggers"], st["strollers"], st["chat"], (Time.get_ticks_msec() - t0) / 1000.0])
	report.call(st["working"] >= 1, "a gardener works at a hedge / lawn with shears or a rake (%d working)" % st["working"])
	report.call(st["cops"] >= 2, "higher risk: %d extra officers walk the beat in the villas" % st["cops"])
	var roles_ok: bool = true
	for r: Dictionary in vl.people.values():
		var cw := r.get("npc") as CityWalker if is_instance_valid(r.get("npc")) else null
		if cw == null:
			continue
		match str(r["kind"]):
			"security":
				roles_ok = roles_ok and cw.role == CityWalker.Role.SECURITY and not cw.can_be_customer()
			"gardener":
				roles_ok = roles_ok and cw.role == CityWalker.Role.GARDENER and not cw.can_be_customer()
			"chat":
				roles_ok = roles_ok and cw.role == CityWalker.Role.RICH and VillaLife.RICH_VARIANTS.has(cw.variant) \
						and cw.can_be_customer()
	report.call(roles_ok, "rich residents in suits / dresses deal; gardeners (green) and security (dark suits) don't")
	# Strollers / joggers really move along the loop.
	var walker: Pedestrian = null
	for r: Dictionary in vl.people.values():
		if str(r["kind"]) == "jogger" and is_instance_valid(r.get("npc")):
			walker = r["npc"]
	var moved: float = 0.0
	if walker:
		var from: Vector3 = walker.global_position
		await tree.create_timer(4.0).timeout
		if is_instance_valid(walker):
			moved = walker.global_position.distance_to(from)
	report.call(moved > 3.0, "a jogger runs along the villa street (%.1f m in 4 s)" % moved)
	# The extra officers really walk the beat (Bayview has no navmesh: VillaLife steers them along VillaPatrol*).
	var cops: Array[Node3D] = []
	for r: Dictionary in vl.people.values():
		if str(r["kind"]) == "cop" and is_instance_valid(r.get("npc")):
			cops.append(r["npc"])
	var c_from: Array = cops.map(func(c: Node3D) -> Vector3: return c.global_position)
	var cop_moved: float = 0.0
	var tc: int = Time.get_ticks_msec()
	while Time.get_ticks_msec() - tc < 20000 and cop_moved <= 4.0:
		await tree.create_timer(0.5).timeout
		for k: int in cops.size():
			if is_instance_valid(cops[k]):
				cop_moved = maxf(cop_moved, cops[k].global_position.distance_to(c_from[k]))
	report.call(cop_moved > 4.0, "an extra officer walks the beat (%.1f m, nav %s, beat %d points)" % [cop_moved,
			sp.get("nav", true), (sp.get("patrol", []) as Array).size()])
	# No luxury car parked on top of one of A's own driveway cars.
	var clash: String = ""
	for c: Node3D in vl.parked:
		for d: Node in world.find_children("*", "DisplayCar", true, false):
			if d is Node3D and (d as Node3D).global_position.distance_to(c.global_position) < 3.0 and not d.is_queued_for_deletion():
				clash = "%s on %s" % [c.name, d.name]
	report.call(clash == "", "parked luxury cars stand on free driveways%s" % (" - " + clash if clash else ""))

	# Rich customers: only the top quality, and a lot of money.
	GameState.world["quality"] = {}
	var none: Pedestrian = vl.make_customer()
	GameState.world["quality"] = {"weed_bag": Quality.MAX}
	var buyer: Pedestrian = vl.make_customer()
	var base: float = float(ItemDB.get_item(&"weed_bag").base_price)
	report.call(none == null, "no premium made yet: the rich don't text")
	report.call(buyer != null and buyer.product == "weed_bag_q3" and buyer.wants >= 1
			and buyer.offer >= roundi(buyer.wants * base * Quality.PRICE[3] * float(Zones.PRICE[&"villas"]) * 0.98),
			"a rich customer wants %s x %d for €%d (only premium; ~%.1fx a standard bag in the village)" % [
			buyer.product if buyer else "-", buyer.wants if buyer else 0, buyer.offer if buyer else 0,
			float(buyer.offer) / maxf(1.0, buyer.wants * base) if buyer else 0.0])
	if buyer:
		buyer.wants = 0

	# Security + police risk (needs a player).
	var p: Player = null
	for n: Node in tree.get_nodes_in_group(&"players"):
		p = n as Player
	var own: bool = false
	if p == null:
		p = (load("res://scenes/player/player.tscn") as PackedScene).instantiate()
		p.auto_walk = true
		p.name = "1"
		p.player_name = "Villa"
		world.get_node("Players").add_child(p)
		own = true
		await tree.physics_frame
	var old_pos: Vector3 = p.global_position
	Wanted.enabled = true
	var guard: CityWalker = null
	for r: Dictionary in vl.people.values():
		if str(r["kind"]) == "security" and is_instance_valid(r.get("npc")):
			guard = r["npc"]
	if guard:
		var face: Vector3 = -guard.global_basis.z
		face.y = 0.0
		p.net_weapon = 0
		p.teleport(guard.global_position + face.normalized() * 2.5 + Vector3.UP * 0.2)
		p.auto_target = p.global_position  # (an auto_walk player walks to auto_target: stand still here)
		var w0: int = vl.warnings
		t0 = Time.get_ticks_msec()
		while Time.get_ticks_msec() - t0 < 15000 and vl.warnings == w0:
			await tree.create_timer(0.5).timeout
		report.call(vl.warnings > w0, "hanging round a villa gate: security sends you on")
		var c0: int = vl.police_calls
		p.net_weapon = 1
		t0 = Time.get_ticks_msec()
		while Time.get_ticks_msec() - t0 < 6000 and vl.police_calls == c0:
			await tree.create_timer(0.5).timeout
		report.call(vl.police_calls > c0 and p.wanted_stars >= 1, "a drawn gun near security: the police are called (%d star)"
				% p.wanted_stars)
		p.net_weapon = 0
	else:
		report.call(false, "no security guard to test")
	Wanted.clear(p, "test")
	p.teleport(centre + Vector3.UP * 0.3)
	p.auto_target = p.global_position
	await tree.create_timer(0.3).timeout
	p.host_last_shot = Time.get_ticks_msec() / 1000.0
	await tree.create_timer(2.5).timeout
	var shot_stars: int = p.wanted_stars
	Wanted.clear(p, "test")
	var victim: Node3D = null
	for r: Dictionary in vl.people.values():
		if str(r["kind"]) in ["stroller", "chat", "jogger"] and is_instance_valid(r.get("npc")):
			victim = r["npc"]
	if victim:
		victim.global_position = centre + Vector3.UP * 0.1
		vl.on_kill(p, victim)
	var kill_stars: int = p.wanted_stars
	Wanted.clear(p, "test")
	report.call(shot_stars >= 1 and kill_stars >= 2, "a shot in the villas: %d star (the neighbours call), a kill: %d stars"
			% [shot_stars, kill_stars])

	# Traffic: luxury cars on the route(s) through the district.
	await tree.create_timer(0.5).timeout
	report.call(vl.status()["luxury_cars"] >= 1 or not vl._traffic_done,
			"expensive cars in the traffic through the villas: %d" % vl.status()["luxury_cars"])

	# Night: the residents and the gardeners are in; security and police stay.
	p.teleport(centre + Vector3(0, 0.3, -150))  # (nobody watching: they go at once)
	p.auto_target = p.global_position
	VillaLife.force_hours = 23.0
	t0 = Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < 20000:
		await tree.create_timer(0.5).timeout
		st = vl.status()
		if st["gardeners"] == 0 and st["strollers"] == 0 and st["chat"] == 0 and st["joggers"] == 0:
			break
	report.call(st["gardeners"] == 0 and st["strollers"] == 0 and st["chat"] == 0 and st["security"] >= 1 and st["cops"] >= 2,
			"23:00: residents and gardeners are in, %d security + %d officers stay (%s)" % [st["security"], st["cops"], st])

	# In reach along the whole edge (not only round the middle); a waiting customer is not lost when you walk off.
	var box: Rect2 = VillaLife.rects[0]
	var mid: Vector2 = box.get_center()
	report.call(VillaLife.in_reach(Vector3(box.position.x - 50.0, 0, mid.y), VillaLife.SIM_RANGE)
			and VillaLife.in_reach(Vector3(box.end.x + 50.0, 0, mid.y), VillaLife.SIM_RANGE)
			and not VillaLife.in_reach(Vector3(mid.x, 0, box.position.y - 100.0), VillaLife.SIM_KEEP),
			"the people are out before you reach the district's edge (50 m), gone 100 m away")
	VillaLife.force = false
	VillaLife.force_hours = -1.0
	var left: Pedestrian = null
	for r: Dictionary in vl.people.values():
		if is_instance_valid(r.get("npc")) and str(r["kind"]) == "security":
			left = r["npc"]
	if left:
		left.wants = 1
		vl._clear()
		var kept: bool = vl.people.values().any(func(r: Dictionary) -> bool: return r.get("npc") == left)
		left.wants = 0
		vl._clear()
		report.call(kept and vl.people.is_empty() and left.is_queued_for_deletion(),
				"walking off: a waiting customer stays until the deal is over, then goes too")
	vl._clear()
	for c: Node in vl.luxury_cars:
		if is_instance_valid(c):
			c.queue_free()
	vl.luxury_cars.clear()
	if is_instance_valid(vl.patrol_car):
		vl.patrol_car.queue_free()
	vl._traffic_done = false
	if old_q == null:
		GameState.world.erase("quality")
	else:
		GameState.world["quality"] = old_q
	Wanted.enabled = old_enabled
	p.teleport(old_pos)
	if own:
		p.queue_free()
	await tree.create_timer(0.5).timeout
