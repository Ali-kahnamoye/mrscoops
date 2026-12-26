extends CanvasLayer
## v13/v16 pause menu: ESC toggles pause. Single-player pauses the tree; in co-op the host
## pauses/resumes everyone (clients request the toggle from the host). CONTROLS shows the key card.

var main = null
var panel: Control
var title: Label
var open := false
var ctrl_panel: Control = null

func _ready() -> void:
	layer = 30
	process_mode = Node.PROCESS_MODE_ALWAYS
	visible = false
	_build()

func _build() -> void:
	var dim := ColorRect.new()
	dim.color = Color(0.01, 0.012, 0.02, 0.82)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(dim)

	panel = Control.new()
	panel.position = Vector2(440, 78)
	panel.size = Vector2(400, 566)
	add_child(panel)

	var bg := ColorRect.new()
	bg.color = Color(0.07, 0.08, 0.12, 0.97)
	bg.position = Vector2.ZERO
	bg.size = panel.size
	panel.add_child(bg)
	var stripe := ColorRect.new()
	stripe.color = Cfg.C_BRAND_RED
	stripe.position = Vector2.ZERO
	stripe.size = Vector2(400, 6)
	panel.add_child(stripe)

	title = Label.new()
	title.text = "PAUSED"
	title.position = Vector2(0, 22)
	title.size = Vector2(400, 50)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 40)
	title.add_theme_color_override("font_color", Color(1.0, 0.92, 0.75))
	panel.add_child(title)

	var hint := Label.new()
	hint.text = "ESC — resume"
	hint.position = Vector2(0, 70)
	hint.size = Vector2(400, 24)
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hint.add_theme_font_size_override("font_size", 15)
	hint.add_theme_color_override("font_color", Color(0.6, 0.65, 0.75))
	panel.add_child(hint)

	var labels := ["RESUME", "CONTROLS", "SETTINGS", "RESTART", "MAIN MENU", "QUIT TO DESKTOP"]
	for i in labels.size():
		var b := Button.new()
		b.text = labels[i]
		b.position = Vector2(40, 92 + i * 59)
		b.size = Vector2(320, 50)
		b.add_theme_font_size_override("font_size", 21)
		var sb := StyleBoxFlat.new()
		sb.bg_color = Color(0.13, 0.14, 0.20)
		sb.border_color = Color(0.88, 0.22, 0.27)
		sb.set_border_width_all(2)
		b.add_theme_stylebox_override("normal", sb)
		b.add_theme_stylebox_override("hover", sb)
		b.add_theme_stylebox_override("pressed", sb)
		b.pressed.connect(_on_button.bind(i))
		panel.add_child(b)

	var net_hint := Label.new()
	net_hint.text = "Co-op: the host pauses for everyone."
	net_hint.position = Vector2(0, 470)
	net_hint.size = Vector2(400, 22)
	net_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	net_hint.add_theme_font_size_override("font_size", 13)
	net_hint.add_theme_color_override("font_color", Color(0.5, 0.55, 0.62))
	panel.add_child(net_hint)

	# CONTROLS overlay card (v16)
	ctrl_panel = Control.new()
	ctrl_panel.position = Vector2(300, 100)
	ctrl_panel.size = Vector2(680, 520)
	ctrl_panel.visible = false
	add_child(ctrl_panel)
	var cbg := ColorRect.new()
	cbg.color = Color(0.05, 0.055, 0.085, 0.98)
	cbg.size = ctrl_panel.size
	ctrl_panel.add_child(cbg)
	var cstripe := ColorRect.new()
	cstripe.color = Cfg.C_BRAND_RED
	cstripe.size = Vector2(680, 5)
	ctrl_panel.add_child(cstripe)
	var ct := Label.new()
	ct.text = "CONTROLS"
	ct.position = Vector2(28, 18)
	ct.size = Vector2(400, 40)
	ct.add_theme_font_size_override("font_size", 30)
	ct.add_theme_color_override("font_color", Color(1.0, 0.92, 0.75))
	ctrl_panel.add_child(ct)
	var lines := PackedStringArray()
	lines.append("Mouse — look            ESC — close / resume")
	for a in Settings.ACTIONS:
		var id: String = a["id"]
		lines.append("%s — %s" % [Settings.code_label(int(Settings.bindings.get(id, a["default"]))), str(a["label"])])
	lines.append("C / CTRL — crouch (quiet)      E on a chair — sit / stand")
	lines.append("A / D — cycle character (lobby)   F1 — this card")
	var cl := Label.new()
	cl.text = "\n".join(lines)
	cl.position = Vector2(28, 70)
	cl.size = Vector2(624, 400)
	cl.add_theme_font_size_override("font_size", 16)
	cl.add_theme_color_override("font_color", Color(0.86, 0.89, 0.94))
	ctrl_panel.add_child(cl)

func _net():
	return main.get_node_or_null("/root/Net") if main != null else null

func _net_on() -> bool:
	var n = _net()
	return n != null and n.active()

func _is_host() -> bool:
	var n = _net()
	return n != null and n.is_host()

func _in_game() -> bool:
	return main != null and main.game != null and main.ending == null

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		if main != null and main.get("_settings_from_pause") == true:
			return
		if ctrl_panel != null and ctrl_panel.visible and (event.physical_keycode == KEY_ESCAPE or event.physical_keycode == KEY_F1):
			ctrl_panel.visible = false
			get_viewport().set_input_as_handled()
			return
		if event.physical_keycode == KEY_ESCAPE and _in_game():
			toggle()
			get_viewport().set_input_as_handled()
		elif event.physical_keycode == KEY_F1 and _in_game():
			ctrl_panel.visible = not ctrl_panel.visible
			get_viewport().set_input_as_handled()

func toggle() -> void:
	if open:
		close()
	else:
		do_open()

func do_open() -> void:
	open = true
	visible = true
	if ctrl_panel != null:
		ctrl_panel.visible = false
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	get_tree().paused = true
	if _net_on():
		if _is_host():
			_net().set_paused(true)
		else:
			_net().request_pause()

func close() -> void:
	var was := open
	open = false
	visible = false
	get_tree().paused = false
	if was and _net_on():
		if _is_host():
			_net().set_paused(false)
		else:
			_net().request_pause()      # ask the host to resume everyone
	if _in_game() and main != null and main.game != null and not main.game.net_client_stopped:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

func open_from_net() -> void:
	open = true
	visible = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	get_tree().paused = true

func toggle_from_net() -> void:
	# host only: a client asked to toggle the pause
	if open:
		open = false
		visible = false
		get_tree().paused = false
		_net().set_paused(false)
	else:
		open = true
		visible = true
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
		get_tree().paused = true
		_net().set_paused(true)

func close_silent() -> void:
	open = false
	visible = false
	get_tree().paused = false

func _on_button(i: int) -> void:
	match i:
		0:
			close()
		1:
			if ctrl_panel != null:
				ctrl_panel.visible = not ctrl_panel.visible
		2:
			if main != null:
				main.open_settings_from_pause()
		3:
			close()
			if _net_on():
				if _is_host():
					_net().restart_all()
				else:
					_net().request_restart()
			elif main != null and main.game != null:
				main.start_game(main.game.char_index)
		4:
			close_silent()
			if _net_on():
				_net().leave()
			if main != null:
				main.show_menu()
		5:
			get_tree().paused = false
			get_tree().quit()
