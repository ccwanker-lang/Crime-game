class_name ScenarioMenu
extends CanvasLayer
## F9: the test scenarios (Scenarios.LIST) in a centred window that always fits the screen: a search field (typing
## filters at once), "Nieuw om te testen" on top, then the collapsible groups (Scenarios.GROUPS), all in one scroll
## list. Click or Enter starts a scenario (up / down picks one); the tick "getest" is kept in
## user://scenario_tested.json and takes it out of the "Nieuw" group. Texts are Dutch: this menu is for the user.
## Starting restarts the host into a fresh test game (the real save is written first and left alone).
## While a scenario runs, a small banner at the top says so.

const NEW_GROUP: String = "new"
const MAX_SIZE: Vector2 = Vector2(980, 900)
const MARGIN: Vector2 = Vector2(48, 56)
const ACCENT: Color = Color(1.0, 0.8, 0.3)
const DIM: Color = Color(1, 1, 1, 0.65)
const PICKED: Color = Color(1.0, 0.8, 0.3, 0.16)
const HOVER: Color = Color(1, 1, 1, 0.07)

## Open groups + the search text survive a restart into a scenario (the World is new, this is not).
static var _open: Dictionary = {NEW_GROUP: true}
static var _last_id: String = ""

var search: LineEdit
var scroll: ScrollContainer
var frame: PanelContainer
var _root: Control
var _list: VBoxContainer
var _info: Label
var _count: Label
var _banner: Label
var _rows: Array[Dictionary] = []  # the visible scenario rows, top to bottom: {row, node, group}
var _picked: int = -1
var _mouse_before: Input.MouseMode = Input.MOUSE_MODE_CAPTURED


func _ready() -> void:
	layer = 50
	process_mode = Node.PROCESS_MODE_ALWAYS
	_banner = Label.new()
	_banner.text = "TESTSCENARIO - niet je echte save (Esc > Leave to menu = terug naar je eigen game)   F9 = scenario's"
	_banner.add_theme_color_override("font_color", ACCENT)
	_banner.add_theme_color_override("font_outline_color", Color.BLACK)
	_banner.add_theme_constant_override("outline_size", 6)
	_banner.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	_banner.position.y = 6
	_banner.visible = SaveManager.scenario_mode
	add_child(_banner)


func is_open() -> bool:
	return _root != null and _root.visible


## Built on the first F9 (nobody pays for 145 rows who never opens it).
func _build() -> void:
	_root = Control.new()
	_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_root.visible = false
	add_child(_root)
	var shade := ColorRect.new()  # (also keeps clicks beside the window away from the game)
	shade.color = Color(0, 0, 0, 0.45)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_root.add_child(shade)
	frame = PanelContainer.new()
	_root.add_child(frame)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 8)
	frame.add_child(box)

	var head := HBoxContainer.new()
	box.add_child(head)
	var title := Label.new()
	title.text = "Testscenario's"
	title.add_theme_font_size_override("font_size", 24)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(title)
	_count = Label.new()
	_count.modulate = DIM
	head.add_child(_count)
	var shut := Button.new()
	shut.text = "Sluiten (Esc)"
	shut.focus_mode = Control.FOCUS_NONE
	shut.pressed.connect(toggle)
	head.add_child(shut)

	search = LineEdit.new()
	search.placeholder_text = "Zoeken... (bv. politie, auto, bayview)"
	search.clear_button_enabled = true
	search.text_changed.connect(func(_t: String) -> void: refresh(true))
	box.add_child(search)

	scroll = ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_ALWAYS
	box.add_child(scroll)
	_list = VBoxContainer.new()
	_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_list.add_theme_constant_override("separation", 2)
	scroll.add_child(_list)

	_info = Label.new()
	_info.modulate = DIM
	_info.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_info.text = "Klik of Enter = starten.  Pijltjes = kiezen.  Vinkje = getest.  Je echte save blijft veilig."
	box.add_child(_info)
	get_viewport().size_changed.connect(_fit)
	_fit()


## The window in the middle, never larger than the screen.
func _fit() -> void:
	var screen: Vector2 = get_viewport().get_visible_rect().size
	var size: Vector2 = (screen - MARGIN).min(MAX_SIZE)
	frame.size = size
	frame.position = ((screen - size) / 2.0).round()


static func _matches(row: Array, words: PackedStringArray) -> bool:
	var group_title: String = ""
	for g: Array in Scenarios.GROUPS:
		if g[0] == row[1]:
			group_title = g[1]
	var hay: String = _plain("%s %s %s %s" % [row[0], row[2], row[3], group_title])
	for w: String in words:
		if not hay.contains(w):
			return false
	return true


## Lower case, without the accents people don't type.
static func _plain(t: String) -> String:
	return t.to_lower().replace("ï", "i").replace("ë", "e").replace("é", "e").replace("_", " ")


## Rebuild the list from the search text, the open groups and the ticks.
func refresh(from_top: bool = false) -> void:
	var words: PackedStringArray = _plain(search.text).split(" ", false)
	var keep: String = str(_rows[_picked]["row"][0]) if _picked >= 0 and _picked < _rows.size() else _last_id
	for c: Node in _list.get_children():
		_list.remove_child(c)
		c.queue_free()
	_rows.clear()
	_picked = -1
	var fresh: Array = Scenarios.LIST.filter(func(r: Array) -> bool: return Scenarios.is_new(r))
	fresh.sort_custom(func(a: Array, b: Array) -> bool: return str(a[4]) > str(b[4]))
	var found: Dictionary = {}
	for g: Array in [[NEW_GROUP, "Nieuw om te testen"]] + Scenarios.GROUPS:
		var all: Array = fresh if g[0] == NEW_GROUP else Scenarios.LIST.filter(func(r: Array) -> bool: return r[1] == g[0])
		var show: Array = all.filter(func(r: Array) -> bool: return _matches(r, words))
		if show.is_empty() and (not words.is_empty() or g[0] != NEW_GROUP):
			continue
		var opened: bool = not words.is_empty() or _open.get(g[0], false)
		_add_header(g, all, show.size(), opened, not words.is_empty())
		if show.is_empty():
			var none := Label.new()
			none.text = "     Alles getest. Mooi!"
			none.modulate = DIM
			_list.add_child(none)
		for r: Array in show:
			found[r[0]] = true
			if opened:
				_add_row(r, str(g[0]))
	_count.text = "%d gevonden   " % found.size() if not words.is_empty() else "%d nieuw, %d in totaal   " % [
			fresh.size(), Scenarios.LIST.size()]
	if found.is_empty() and not words.is_empty():
		var nothing := Label.new()
		nothing.text = "Niets gevonden voor \"%s\"." % search.text
		_list.add_child(nothing)
	if from_top:
		scroll.scroll_vertical = 0
		_pick(0 if not _rows.is_empty() else -1)
	else:
		for i: int in _rows.size():
			if _rows[i]["row"][0] == keep:
				_pick(i)
				break


func _add_header(g: Array, all: Array, shown: int, opened: bool, searching: bool) -> void:
	var b := Button.new()
	var tested: int = all.filter(func(r: Array) -> bool: return Scenarios.is_tested(r)).size()
	b.text = "%s  %s   (%s)" % ["▼" if opened else "▶", g[1], str(shown) if searching or g[0] == NEW_GROUP
			else "%d, %d getest" % [all.size(), tested]]
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	b.focus_mode = Control.FOCUS_NONE
	b.clip_text = true
	b.add_theme_font_size_override("font_size", 18)
	if g[0] == NEW_GROUP:
		b.add_theme_color_override("font_color", ACCENT)
	b.disabled = searching  # (a search opens every group with a hit)
	b.pressed.connect(func() -> void:
		_open[g[0]] = not _open.get(g[0], false)
		refresh())
	_list.add_child(b)


func _add_row(r: Array, group: String) -> void:
	var i: int = _rows.size()
	var back := PanelContainer.new()
	back.mouse_filter = Control.MOUSE_FILTER_PASS  # (the wheel goes on to the scroll list)
	back.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	var line := HBoxContainer.new()
	line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	back.add_child(line)
	var texts := VBoxContainer.new()
	texts.mouse_filter = Control.MOUSE_FILTER_IGNORE
	texts.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	texts.add_theme_constant_override("separation", 0)
	line.add_child(texts)
	var title := Label.new()
	title.text = str(r[2])
	texts.add_child(title)
	var what := Label.new()
	what.text = str(r[3])
	what.modulate = DIM
	what.add_theme_font_size_override("font_size", 13)
	texts.add_child(what)
	for l: Label in [title, what]:
		l.clip_text = true
		l.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var tick := CheckBox.new()
	tick.text = "getest"
	tick.focus_mode = Control.FOCUS_NONE
	tick.button_pressed = Scenarios.is_tested(r)
	tick.toggled.connect(func(on: bool) -> void:
		Scenarios.set_tested(r, on)
		refresh.call_deferred())
	line.add_child(tick)
	back.gui_input.connect(func(e: InputEvent) -> void:
		var click := e as InputEventMouseButton
		if click and click.pressed and click.button_index == MOUSE_BUTTON_LEFT:
			back.accept_event()
			_start(str(r[0])))
	back.mouse_entered.connect(func() -> void: _paint(i, true))
	back.mouse_exited.connect(func() -> void: _paint(i, false))
	_list.add_child(back)
	_rows.append({"row": r, "node": back, "group": group})
	_paint(i, false)


func _paint(i: int, hover: bool) -> void:
	if i < 0 or i >= _rows.size():
		return
	var box := StyleBoxFlat.new()
	box.bg_color = PICKED if i == _picked else (HOVER if hover else Color.TRANSPARENT)
	box.set_corner_radius_all(6)
	box.content_margin_left = 22.0
	box.content_margin_right = 8.0
	box.content_margin_top = 3.0
	box.content_margin_bottom = 3.0
	(_rows[i]["node"] as PanelContainer).add_theme_stylebox_override("panel", box)


func _pick(i: int) -> void:
	var old: int = _picked
	_picked = i
	_paint(old, false)
	if i < 0:
		return
	_paint(i, false)
	await get_tree().process_frame  # (the rows have their place only after the layout)
	if _picked == i and i < _rows.size():
		scroll.ensure_control_visible(_rows[i]["node"])


func _input(event: InputEvent) -> void:
	var key := event as InputEventKey
	if key and key.pressed and not key.echo and key.physical_keycode == KEY_F9:
		toggle()
		get_viewport().set_input_as_handled()
		return
	if not is_open():
		return
	if event.is_action_pressed(&"ui_cancel") or event.is_action_pressed(&"release_mouse"):
		toggle()
		get_viewport().set_input_as_handled()
		return
	if key == null or not key.pressed:
		return
	match key.keycode:
		KEY_DOWN:
			if not _rows.is_empty():
				_pick(mini(_picked + 1, _rows.size() - 1))
		KEY_UP:
			if not _rows.is_empty():
				_pick(maxi(_picked - 1, 0))
		KEY_PAGEDOWN:
			scroll.scroll_vertical += int(scroll.size.y * 0.9)
		KEY_PAGEUP:
			scroll.scroll_vertical -= int(scroll.size.y * 0.9)
		KEY_ENTER, KEY_KP_ENTER:
			if not key.echo and _picked >= 0 and _picked < _rows.size():
				_start(str(_rows[_picked]["row"][0]))
		_:
			return  # (typing goes to the search field)
	get_viewport().set_input_as_handled()


## While it is open no key reaches the game (Tab, B, 1-8 ...).
func _unhandled_input(event: InputEvent) -> void:
	if is_open() and event is InputEventKey:
		get_viewport().set_input_as_handled()


func toggle() -> void:
	if _root == null:
		_build()
	_root.visible = not _root.visible
	if _root.visible:
		_mouse_before = Input.mouse_mode
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
		search.text = ""
		refresh()
		_fit()
		search.grab_focus()
	else:
		search.release_focus()
		Input.mouse_mode = _mouse_before  # (from the pause menu: the mouse stays free)


func _start(id: String) -> void:
	if not multiplayer.is_server():
		_info.text = "Alleen de host kan een scenario starten (de game herstart)."
		return
	_last_id = id
	_root.visible = false
	get_tree().paused = false
	Scenarios.restart_into(get_tree(), id)
