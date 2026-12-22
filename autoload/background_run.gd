extends Node
## Fixed rule (user 2026-12-23): test / tool instances never disturb the user's own game. With the user arg `--bg`
## (added by tools/bg_godot.py to every windowed run) the window can't take the focus (WINDOW_FLAG_NO_FOCUS), is
## never fullscreen / always on top, and the master bus is muted (on top of `--audio-driver Dummy`).
## `BackgroundRun.active` lets other code skip anything that would grab attention (e.g. window mode changes).

var active: bool = false


func _init() -> void:
	active = "--bg" in OS.get_cmdline_user_args()
	if not active:
		return
	if DisplayServer.get_name() != "headless":
		DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_NO_FOCUS, true)
		DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_ALWAYS_ON_TOP, false)
		if DisplayServer.window_get_mode() != DisplayServer.WINDOW_MODE_WINDOWED:
			DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)


func _ready() -> void:
	if active:
		AudioServer.set_bus_mute(0, true)
