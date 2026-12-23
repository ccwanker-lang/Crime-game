class_name ScenarioMenuTest
extends RefCounted
## Self-test check "scenario_menu" (user 2026-12-23): every scenario has a group, title, one line and a date; the F9
## window fits every screen size and scrolls; search, groups and the "getest" tick work (on its own tick file).

const SCREENS: Array[Vector2i] = [Vector2i(1280, 720), Vector2i(1366, 768), Vector2i(1920, 1080)]
const TICKS: String = "user://scenario_tested_selftest.json"


static func run(t: Node, _world: Node3D) -> void:
	var tree: SceneTree = t.get_tree()
	var report := func(ok: bool, text: String) -> void: t.call("_report", ok, text)
	var groups: Array = Scenarios.GROUPS.map(func(g: Array) -> String: return g[0])
	var source: String = FileAccess.get_file_as_string("res://scripts/debug/scenarios.gd")
	var date := RegEx.create_from_string("^\\d{4}-\\d\\d-\\d\\d[a-z]?$")
	var bad: Array[String] = []
	var ids: Dictionary = {}
	for r: Array in Scenarios.LIST:
		if r.size() != 6 or ids.has(r[0]) or not groups.has(r[1]) or str(r[2]).length() < 3 or str(r[2]).length() > 45 \
				or str(r[3]).length() < 10 or str(r[3]).length() > 110 or date.search(str(r[4])) == null:
			bad.append(str(r[0]))
		elif not Scenarios.SCENES.has(r[0]) and source != "" and source.count("\"%s\"" % r[0]) < 2:
			bad.append("%s (no branch in run)" % r[0])
		ids[r[0]] = true
	report.call(bad.is_empty(), "%d scenarios with a group, short title, one line and a date%s" % [ids.size(),
			"" if bad.is_empty() else " - WRONG: " + ", ".join(bad)])

	var real_path: String = Scenarios.tested_path
	var real_open: Dictionary = ScenarioMenu._open
	var mouse: Input.MouseMode = Input.mouse_mode
	Scenarios.tested_path = TICKS
	DirAccess.remove_absolute(TICKS)
	Scenarios._tested_from = ""
	for screen: Vector2i in SCREENS:
		ScenarioMenu._open = {ScenarioMenu.NEW_GROUP: true}
		for g: String in groups:
			ScenarioMenu._open[g] = true  # (the longest list there can be)
		var view := SubViewport.new()
		view.size = screen
		tree.root.add_child(view)
		var menu := ScenarioMenu.new()
		view.add_child(menu)
		menu.toggle()
		for i: int in 4:
			await tree.process_frame
		var rect: Rect2 = menu.frame.get_global_rect()
		var last: Control = menu._rows[-1]["node"]
		var too_wide: bool = menu._rows.any(func(x: Dictionary) -> bool:
			return (x["node"] as Control).get_global_rect().end.x > rect.end.x)
		menu.scroll.scroll_vertical = 1000000
		await tree.process_frame
		await tree.process_frame
		report.call(Rect2(Vector2.ZERO, screen).encloses(rect) and not too_wide
				and absf(rect.get_center().x - screen.x / 2.0) < 2.0
				and menu.scroll.get_global_rect().grow(1.0).encloses(last.get_global_rect()),
				"%dx%d: the window %s fits, all %d rows open, scrolls to the last one" % [screen.x, screen.y, rect,
				menu._rows.size()])
		if screen == SCREENS[-1]:
			await _use(menu, tree, report)
		view.queue_free()
	Scenarios.tested_path = real_path
	Scenarios._tested_from = ""
	DirAccess.remove_absolute(TICKS)
	ScenarioMenu._open = real_open
	Input.mouse_mode = mouse


static func _use(menu: ScenarioMenu, tree: SceneTree, report: Callable) -> void:
	menu.search.text = "cocaine lab"
	menu.refresh(true)
	var hits: Array = menu._rows.map(func(x: Dictionary) -> String: return x["row"][0])
	menu.search.text = "zzzz"
	menu.refresh(true)
	var none: int = menu._rows.size()
	menu.search.text = ""
	ScenarioMenu._open = {ScenarioMenu.NEW_GROUP: true}
	menu.refresh(true)
	var only_new: bool = not menu._rows.is_empty() and menu._rows.all(func(x: Dictionary) -> bool: return x["group"] == "new")
	report.call(hits.has("coke_staff") and hits.size() < 8 and none == 0 and only_new,
			"typing filters at once (%s), closed groups show no rows" % ", ".join(hits))
	var before: int = menu._rows.size()
	var row: Array = menu._rows[0]["row"]
	Scenarios.set_tested(row, true)
	Scenarios._tested_from = ""  # (read back from the file, like the next start of the game)
	menu.refresh()
	var newer: Array = row.duplicate()
	newer[4] = str(row[4]) + "b"
	report.call(menu._rows.size() == before - 1 and Scenarios.is_tested(row) and Scenarios.is_new(newer),
			"the tick 'getest' takes %s out of 'Nieuw' (%d -> %d), a later change brings it back" % [row[0], before,
			menu._rows.size()])
	var down := InputEventKey.new()
	down.keycode = KEY_DOWN
	down.pressed = true
	menu._pick(0)
	menu._input(down)
	report.call(menu._picked == 1, "arrow keys pick a scenario (Enter starts it)")
	menu.toggle()
	await tree.process_frame
