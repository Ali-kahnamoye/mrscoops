extends Node
## Settings autoload: key bindings (InputMap actions), graphics preset, FPS limit.
## Persists to user://settings.cfg. Emits `changed` after any edit.

signal changed

const SAVE_PATH := "user://settings.cfg"
const PRESET_NAMES := ["Low", "Medium", "High"]
const FPS_CHOICES := [0, 30, 60, 120, 144]
const SCALE_CHOICES := [0.6, 0.75, 0.9, 1.0]
const FOV_CHOICES := [70.0, 78.0, 86.0, 94.0]

const ACTIONS := [
	{"id": "move_forward", "label": "Move Forward", "default": KEY_W},
	{"id": "move_back", "label": "Move Back", "default": KEY_S},
	{"id": "move_left", "label": "Move Left", "default": KEY_A},
	{"id": "move_right", "label": "Move Right", "default": KEY_D},
	{"id": "sprint", "label": "Sprint", "default": KEY_SHIFT},
	{"id": "interact", "label": "Interact / Revive", "default": KEY_E},
	{"id": "ability", "label": "Ability", "default": KEY_Q},
	{"id": "sword", "label": "Swing Spirit Blade", "default": -1},
	{"id": "flashlight", "label": "Flashlight", "default": KEY_F},
	{"id": "third_person", "label": "Third-person View", "default": KEY_V},
	{"id": "restart", "label": "Restart (after death)", "default": KEY_R},
]

var bindings := {}
var graphics_preset := 2
var fullscreen := false
var vsync := true
var render_scale := 1.0
var fps_limit := 0
var show_fps := true
var fov := 78.0
var master_volume := 0.8
var mouse_sens := 1.0
var shake_scale := 1.0
const SENS_CHOICES := [0.6, 0.8, 1.0, 1.25, 1.5, 2.0]
const SHAKE_CHOICES := [0.0, 0.5, 1.0]

func _ready() -> void:
	load_cfg()
	_apply_bindings()
	apply_video()
	apply_volume()

func code_label(code: int) -> String:
	if code < 0:
		match -code:
			1:
				return "Mouse Left"
			2:
				return "Mouse Right"
			3:
				return "Mouse Middle"
			4:
				return "Mouse Wheel Up"
			5:
				return "Mouse Wheel Down"
			_:
				return "Mouse %d" % (-code)
	var s := OS.get_keycode_string(code)
	return s if s != "" else ("Key %d" % code)

func _apply_bindings() -> void:
	for a in ACTIONS:
		var id: String = a["id"]
		if InputMap.has_action(id):
			InputMap.action_erase_events(id)
		else:
			InputMap.add_action(id)
		var code: int = int(bindings.get(id, a["default"]))
		_set_action_event(id, code)

func _set_action_event(id: String, code: int) -> void:
	if code < 0:
		var ev := InputEventMouseButton.new()
		ev.button_index = -code
		InputMap.action_add_event(id, ev)
	else:
		var evk := InputEventKey.new()
		evk.physical_keycode = code
		InputMap.action_add_event(id, evk)

func set_binding(action: String, code: int) -> void:
	# if another action already uses this key, send it back to its default
	for a in ACTIONS:
		if a["id"] != action and int(bindings.get(a["id"], -999)) == code:
			bindings[a["id"]] = a["default"]
	bindings[action] = code
	_apply_bindings()
	save_cfg()
	changed.emit()

func reset_bindings() -> void:
	bindings.clear()
	for a in ACTIONS:
		bindings[a["id"]] = a["default"]
	_apply_bindings()
	save_cfg()
	changed.emit()

func cycle_preset(dir: int = 1) -> void:
	graphics_preset = (graphics_preset + dir + PRESET_NAMES.size()) % PRESET_NAMES.size()
	save_cfg()
	changed.emit()

func cycle_fps() -> void:
	var i := FPS_CHOICES.find(fps_limit)
	fps_limit = FPS_CHOICES[(i + 1) % FPS_CHOICES.size()]
	apply_video()
	save_cfg()
	changed.emit()

func cycle_scale() -> void:
	var i := SCALE_CHOICES.find(render_scale)
	if i < 0:
		i = 0
	render_scale = SCALE_CHOICES[(i + 1) % SCALE_CHOICES.size()]
	apply_video()
	save_cfg()
	changed.emit()

func cycle_fov() -> void:
	var i := FOV_CHOICES.find(fov)
	if i < 0:
		i = 0
	fov = FOV_CHOICES[(i + 1) % FOV_CHOICES.size()]
	save_cfg()
	changed.emit()

func toggle_fullscreen() -> void:
	fullscreen = not fullscreen
	apply_video()
	save_cfg()
	changed.emit()

func toggle_vsync() -> void:
	vsync = not vsync
	apply_video()
	save_cfg()
	changed.emit()

func toggle_show_fps() -> void:
	show_fps = not show_fps
	save_cfg()
	changed.emit()

func apply_video() -> void:
	Engine.max_fps = fps_limit
	if DisplayServer.get_name() != "headless":
		DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_ENABLED if vsync else DisplayServer.VSYNC_DISABLED)
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN if fullscreen else DisplayServer.WINDOW_MODE_WINDOWED)
	var vp := get_tree().root
	if vp != null:
		vp.scaling_3d_scale = render_scale

func load_cfg() -> void:
	var cf := ConfigFile.new()
	if cf.load(SAVE_PATH) == OK:
		graphics_preset = int(cf.get_value("video", "preset", graphics_preset))
		fullscreen = bool(cf.get_value("video", "fullscreen", fullscreen))
		vsync = bool(cf.get_value("video", "vsync", vsync))
		render_scale = float(cf.get_value("video", "render_scale", render_scale))
		fps_limit = int(cf.get_value("video", "fps_limit", fps_limit))
		show_fps = bool(cf.get_value("video", "show_fps", show_fps))
		fov = float(cf.get_value("video", "fov", fov))
		master_volume = float(cf.get_value("audio", "master_volume", master_volume))
		mouse_sens = float(cf.get_value("input", "mouse_sens", mouse_sens))
		shake_scale = float(cf.get_value("access", "shake_scale", shake_scale))
		var b = cf.get_value("keys", "bindings", {})
		if typeof(b) == TYPE_DICTIONARY:
			for k in b.keys():
				bindings[str(k)] = int(b[k])
	for a in ACTIONS:
		if not bindings.has(a["id"]):
			bindings[a["id"]] = a["default"]

func save_cfg() -> void:
	var cf := ConfigFile.new()
	cf.set_value("video", "preset", graphics_preset)
	cf.set_value("video", "fullscreen", fullscreen)
	cf.set_value("video", "vsync", vsync)
	cf.set_value("video", "render_scale", render_scale)
	cf.set_value("video", "fps_limit", fps_limit)
	cf.set_value("video", "show_fps", show_fps)
	cf.set_value("video", "fov", fov)
	cf.set_value("audio", "master_volume", master_volume)
	cf.set_value("input", "mouse_sens", mouse_sens)
	cf.set_value("access", "shake_scale", shake_scale)
	cf.set_value("keys", "bindings", bindings)
	cf.save(SAVE_PATH)

func apply_volume() -> void:
	var idx := AudioServer.get_bus_index("Master")
	if idx >= 0:
		AudioServer.set_bus_volume_db(idx, linear_to_db(clampf(master_volume, 0.001, 1.0)))
		AudioServer.set_bus_mute(idx, master_volume <= 0.001)

func cycle_volume(dir: int = 1) -> void:
	var steps := int(round((master_volume + 0.1 * dir) * 10.0))
	if steps > 10:
		steps = 0
	if steps < 0:
		steps = 10
	master_volume = steps / 10.0
	apply_volume()
	save_cfg()

func cycle_sens(dir: int = 1) -> void:
	var i := SENS_CHOICES.find(mouse_sens)
	if i < 0:
		i = 2
	mouse_sens = float(SENS_CHOICES[wrapi(i + dir, 0, SENS_CHOICES.size())])
	save_cfg()

func cycle_shake(dir: int = 1) -> void:
	var i := SHAKE_CHOICES.find(shake_scale)
	if i < 0:
		i = 2
	shake_scale = float(SHAKE_CHOICES[wrapi(i + dir, 0, SHAKE_CHOICES.size())])
	save_cfg()

func reset_defaults() -> void:
	graphics_preset = 2
	fullscreen = false
	vsync = true
	render_scale = 1.0
	fps_limit = 0
	show_fps = true
	fov = 78.0
	master_volume = 0.8
	mouse_sens = 1.0
	shake_scale = 1.0
	reset_bindings()
	apply_volume()
	apply_video()
	save_cfg()
