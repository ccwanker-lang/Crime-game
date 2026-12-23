extends Node
## Pictures of the F9 menu without loading the world (a few seconds, window run: only through tools/bg_godot.py):
##   python tools/bg_godot.py --timeout 60 --path . res://scripts/debug/scenario_menu_shot.tscn
## -> screenshots/scenario_menu_<w>x<h>.png (start) and _zoek.png (searching).


func _ready() -> void:
	Scenarios.tested_path = "user://scenario_tested_selftest.json"
	for size: Vector2i in [Vector2i(1366, 768), Vector2i(1920, 1080)]:
		var view := SubViewport.new()
		view.size = size
		view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
		add_child(view)
		var menu := ScenarioMenu.new()
		view.add_child(menu)
		menu.toggle()
		await _save(view, "scenario_menu_%dx%d.png" % [size.x, size.y])
		menu.search.text = "politie"
		menu.refresh(true)
		await _save(view, "scenario_menu_%dx%d_zoek.png" % [size.x, size.y])
		view.queue_free()
	get_tree().quit()


func _save(view: SubViewport, file: String) -> void:
	for i: int in 8:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	print("[MenuShot] %s %s" % [file, error_string(view.get_texture().get_image().save_png("res://screenshots/" + file))])
