class_name RainLifeTest
extends RefCounted
## Self-test check "rain_life" (SelfTest._check_rain_life), A's request 2026-11-25 (4) item 2: rain in the
## Soundscape (outdoor loop / roof drumming, volume = Weather.rain) and townsfolk in the rain (they hurry, a fixed
## share of the day-rhythm people goes home and stays in until it stops).


static func run(t: Node, world: Node3D) -> void:
	var tree: SceneTree = t.get_tree()
	var report := func(ok: bool, text: String) -> void: t.call("_report", ok, text)
	var w: Weather = Weather.current
	var dn := tree.get_first_node_in_group(&"day_night") as DayNight
	if w == null or dn == null:
		report.call(false, "rain: no Weather / DayNight")
		return
	var old_hours: float = dn.hours
	report.call(ResourceLoader.exists(Soundscape.RAIN) and ResourceLoader.exists(Soundscape.RAIN_ROOF),
			"rain sounds exist (rain.ogg, rain_roof.ogg from gen_ambience.py)")

	# Sound mix.
	var old_zone: String = Soundscape.zone_key
	var old_in: bool = Soundscape.indoors
	w.debug_set(false)
	Soundscape.zone_key = "village_day"
	Soundscape.indoors = false
	var dry: Dictionary = Soundscape.rain_mix()
	w.debug_set(true)
	var out_mix: Dictionary = Soundscape.rain_mix()
	Soundscape.indoors = true
	var in_mix: Dictionary = Soundscape.rain_mix()
	Soundscape.zone_key = "bunker"
	var bunker: Dictionary = Soundscape.rain_mix()
	Soundscape.zone_key = old_zone
	Soundscape.indoors = old_in
	report.call(dry["outdoor"] == 0.0 and dry["roof"] == 0.0 and out_mix["outdoor"] == 1.0 and out_mix["roof"] == 0.0
			and in_mix["outdoor"] == 0.0 and in_mix["roof"] == 1.0 and bunker["roof"] == 0.0 and bunker["outdoor"] == 0.0,
			"rain sound: silent when dry, rain outside, drumming on the roof indoors, nothing in the bunker")

	# Hurry.
	var ped: Pedestrian = (load("res://prefabs/npc/pedestrian.tscn") as PackedScene).instantiate()
	var cop: PoliceOfficer = (load("res://prefabs/npc/police_officer.tscn") as PackedScene).instantiate()
	ped.anim_state = Pedestrian.Anim.WALK
	cop.anim_state = Pedestrian.Anim.WALK
	var wet_ped: float = ped._move_speed()
	var wet_cop: float = cop._move_speed()
	w.debug_set(false)
	var dry_ped: float = ped._move_speed()
	ped.free()
	cop.free()
	report.call(is_equal_approx(wet_ped, Pedestrian.WALK_SPEED * Pedestrian.RAIN_HURRY) and is_equal_approx(dry_ped,
			Pedestrian.WALK_SPEED) and is_equal_approx(wet_cop, Pedestrian.WALK_SPEED),
			"in the rain townsfolk walk %.2f m/s (dry %.2f), officers keep %.2f" % [wet_ped, dry_ped, wet_cop])

	# Day rhythm: a share goes home and stays in.
	dn.set_hours(10.0)
	await t.call("_wait_for_navmesh", world)
	var p: Player = (load("res://scenes/player/player.tscn") as PackedScene).instantiate()
	p.auto_walk = true
	p.name = "1"
	p.player_name = "Rain"
	world.get_node("Players").add_child(p)
	p.teleport(Vector3(-150, 0.3, -380))  # far away: nobody is "seen", so people pop in / out at once
	var rhythm := DayRhythm.new()
	rhythm.name = "DayRhythm"
	rhythm.outside_busiest = 20
	world.add_child(rhythm)
	for i: int in 30:
		await tree.physics_frame
		if not rhythm.people.is_empty():
			break
	await tree.physics_frame
	var before: int = int(rhythm.status()["out"])
	var shy: int = 0
	w.debug_set(true)
	for r: Dictionary in rhythm.people:
		if int(r["block"]) == 0 and rhythm.rain_shy(r):
			shy += 1
	rhythm._tick(false)
	var t0: int = Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < 15000:
		for r: Dictionary in rhythm.people:  # (put the walkers home quickly: the walk itself is tested in day_rhythm)
			if int(r["state"]) == DayRhythm.State.HOMEWARD:
				rhythm._go_in(r)
		rhythm._tick(false)
		if int(rhythm.status()["out"]) <= before - shy:
			break
		await tree.create_timer(0.3).timeout
	var wet_out: int = int(rhythm.status()["out"])
	for i: int in 3:
		rhythm._tick(false)
	var still: int = int(rhythm.status()["out"])
	w.debug_set(false)
	for i: int in 3:
		rhythm._tick(false)
	var after: int = int(rhythm.status()["out"])
	report.call(shy >= before / 4 and shy <= before * 3 / 4 and wet_out == before - shy and still == wet_out,
			"rain at 10:00: %d of %d morning people go home and stay in (%d out in the rain)" % [shy, before, wet_out])
	report.call(after == before, "the rain stops: they come back out (%d out again)" % after)
	rhythm.queue_free()
	for n: Node in world.get_node("NPCs").get_children():
		if n.has_meta(DayRhythm.META):
			n.queue_free()
	p.queue_free()
	w.debug_set(false, 0.0)
	w._locked = false
	dn.set_hours(old_hours)
	await tree.physics_frame
