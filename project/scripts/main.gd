extends Node3D
## App root: environment, main menu, character select, game start, ending handoff.

const GameScript := preload("res://scripts/game.gd")
const SelftestScript := preload("res://scripts/selftest.gd")
const PauseMenuScript := preload("res://scripts/pause_menu.gd")

var ui: CanvasLayer
var art_layer: CanvasLayer
var art_rect: TextureRect
var game = null
var ending = null
var env: WorldEnvironment
var selftest_node = null
var fps_layer: CanvasLayer
var fps_label: Label
var lens_layer: CanvasLayer
var lens_mat: ShaderMaterial
var settings_live: Label = null
var awaiting_action := ""
var _in_settings := false
var _settings_from_pause := false
var _settings_page := 1
var pause_menu = null
var intro_seen := false
var _in_charselect := false
var net_status_label: Label = null
var ip_edit: LineEdit = null

func _ready() -> void:
	_setup_env()
	ui = CanvasLayer.new()
	ui.process_mode = Node.PROCESS_MODE_ALWAYS
	ui.layer = 10
	add_child(ui)
	# v21: generated key art / concept backdrops behind the menus (layer 3, under lens + UI)
	art_layer = CanvasLayer.new()
	art_layer.layer = 3
	add_child(art_layer)
	art_rect = TextureRect.new()
	art_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	art_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	art_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	art_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	art_rect.visible = false
	art_layer.add_child(art_rect)
	# v12 lens post-processing (vignette + grain + chromatic aberration), under the HUD (layer 5)
	lens_layer = CanvasLayer.new()
	lens_layer.layer = 4
	add_child(lens_layer)
	var lens_rect := ColorRect.new()
	lens_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	lens_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	lens_mat = ShaderMaterial.new()
	lens_mat.shader = load("res://shaders/horror_lens.gdshader")
	lens_rect.material = lens_mat
	lens_layer.add_child(lens_rect)
	pause_menu = PauseMenuScript.new()
	pause_menu.main = self
	add_child(pause_menu)
	Net.game_started.connect(_on_net_game_started)
	Net.net_error.connect(_on_net_error)
	Net.pause_in.connect(_on_net_pause)
	Net.restart_in.connect(_on_net_restart)
	Net.lobby_changed.connect(_on_lobby_changed)
	fps_layer = CanvasLayer.new()
	fps_layer.layer = 15
	add_child(fps_layer)
	fps_label = Label.new()
	fps_label.position = Vector2(596, 698)
	fps_label.add_theme_font_size_override("font_size", 14)
	fps_label.add_theme_color_override("font_color", Color(0.72, 1.0, 0.78))
	fps_layer.add_child(fps_label)
	Settings.changed.connect(_on_settings_changed)
	_apply_graphics()

	var args := OS.get_cmdline_user_args()
	Cfg.selftest = "--selftest" in args
	Cfg.perf = "--perf" in args
	if Cfg.selftest or Cfg.perf:
		for a in args:
			if a.begins_with("--shots="):
				Cfg.shots_dir = a.substr(8)
		if Cfg.shots_dir == "":
			Cfg.shots_dir = ProjectSettings.globalize_path("res://../out/screens")
		DirAccess.make_dir_recursive_absolute(Cfg.shots_dir)
		print("[main] selftest mode, shots -> ", Cfg.shots_dir)

	show_menu()
	if Profile.first_run and OS.get_cmdline_user_args().is_empty():
		show_guide(true)

	if Cfg.selftest or Cfg.perf:
		selftest_node = SelftestScript.new()
		selftest_node.main = self
		add_child(selftest_node)
	if "--introtest" in args:
		var it = load("res://scripts/introtest.gd").new()
		it.main = self
		add_child(it)
	if "--v13test" in args:
		var ft = load("res://scripts/featuretest.gd").new()
		ft.main = self
		add_child(ft)
	var ntest_role := ""
	var ntest_ip := "127.0.0.1"
	for a in args:
		if a == "--nettest-host":
			ntest_role = "host"
		elif a.begins_with("--nettest-client"):
			ntest_role = "client"
			if a.begins_with("--nettest-client="):
				ntest_ip = a.substr(17)
	if ntest_role != "":
		var nt = load("res://scripts/nettest.gd").new()
		nt.main = self
		nt.role = ntest_role
		nt.cli_ip = ntest_ip
		add_child(nt)

func _setup_env() -> void:
	env = WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color(0.012, 0.014, 0.022)
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(0.33, 0.38, 0.47)
	e.ambient_light_energy = 1.14
	e.fog_enabled = true
	e.fog_light_color = Color(0.05, 0.06, 0.085)
	e.fog_density = 0.008
	e.set("fog_height", 3.0)
	e.set("fog_height_density", 0.02)
	# v12: volumetric fog turns every ceiling spot into a visible haze cone (god rays)
	e.set("volumetric_fog_enabled", true)
	e.set("volumetric_fog_density", 0.012)
	e.set("volumetric_fog_albedo", Color(0.72, 0.78, 0.86))
	e.set("volumetric_fog_emission", Color(0.003, 0.004, 0.006))
	e.set("volumetric_fog_anisotropy", 0.55)
	e.set("volumetric_fog_length", 64.0)
	e.set("volumetric_fog_detail_spread", 2.0)
	e.set("volumetric_fog_temporal_reprojection_enabled", true)
	e.set("volumetric_fog_temporal_reprojection_amount", 0.9)
	e.set("volumetric_fog_ambient_inject", 0.6)
	e.set("volumetric_fog_sky_affect", 0.4)
	# v23 art pass: ACES tonemap (exposure nudged to 1.12 to keep v22 mean brightness)
	e.tonemap_mode = Environment.TONE_MAPPER_ACES
	e.tonemap_exposure = 1.46
	e.set("glow_enabled", true)
	e.set("glow_intensity", 0.55)
	e.set("glow_bloom", 0.05)
	e.set("glow_strength", 1.0)
	e.set("glow_hdr_threshold", 1.1)
	e.set("ssao_enabled", true)
	e.set("ssao_radius", 1.5)
	e.set("ssao_intensity", 2.4)
	e.set("ssao_power", 1.5)
	e.set("ssao_detail", 0.5)
	e.set("ssao_horizon", 0.06)
	# v12: screen-space reflections on the wet floor patches (High preset)
	e.set("ssr_enabled", true)
	e.set("ssr_max_steps", 56)
	e.set("ssil_enabled", false)
	e.set("ssil_radius", 4.0)
	e.set("ssil_intensity", 1.2)
	e.set("ssr_fade_in", 0.15)
	e.set("ssr_fade_out", 2.0)
	e.set("ssr_depth_tolerance", 0.2)
	e.set("adjustment_enabled", true)
	e.set("adjustment_contrast", 1.08)
	e.set("adjustment_saturation", 1.05)
	e.set("adjustment_brightness", 1.0)
	env.environment = e
	add_child(env)

func _clear_ui() -> void:
	for c in ui.get_children():
		c.queue_free()
	settings_live = null

func _process(_delta: float) -> void:
	if fps_label != null:
		fps_label.visible = Settings.show_fps and not Cfg.selftest
		if Settings.show_fps:
			fps_label.text = "%d FPS" % Engine.get_frames_per_second()
	if settings_live != null and is_instance_valid(settings_live):
		settings_live.text = "Current: %d FPS" % Engine.get_frames_per_second()

func _apply_graphics() -> void:
	if env == null:
		return
	var e: Environment = env.environment
	var p: int = Settings.graphics_preset
	e.fog_density = 0.0035 if p == 0 else 0.008
	# v23 preset table: Low = glow + plain fog | Medium = + SSAO + volumetric fog | High = + SSR + SSIL
	e.set("glow_enabled", true)
	e.set("ssao_enabled", p >= 1)
	e.set("volumetric_fog_enabled", p >= 1)
	e.set("ssr_enabled", p >= 2)
	e.set("ssil_enabled", p >= 2)
	e.set("adjustment_enabled", p >= 1)
	if lens_layer != null:
		lens_layer.visible = p >= 1
	if lens_mat != null:
		lens_mat.set_shader_parameter("grain_amount", 0.016 if p == 1 else 0.022)
		lens_mat.set_shader_parameter("vignette_strength", 0.16 if p == 1 else 0.22)
	if game != null and game.world != null:
		game.world.apply_graphics(p)
	# v24: anti-aliasing per preset - High = MSAA 2x + TAA, Medium = FXAA, Low = off
	var vp := get_viewport()
	if vp != null:
		if p >= 2:
			vp.msaa_3d = Viewport.MSAA_2X
			vp.use_taa = true
			vp.screen_space_aa = Viewport.SCREEN_SPACE_AA_DISABLED
		elif p == 1:
			vp.msaa_3d = Viewport.MSAA_DISABLED
			vp.use_taa = false
			vp.screen_space_aa = Viewport.SCREEN_SPACE_AA_FXAA
		else:
			vp.msaa_3d = Viewport.MSAA_DISABLED
			vp.use_taa = false
			vp.screen_space_aa = Viewport.SCREEN_SPACE_AA_DISABLED
	if game != null and game.player != null:
		if game.player.cam != null:
			game.player.cam.fov = Settings.fov
		if game.player.cam3 != null:
			game.player.cam3.fov = Settings.fov

func _on_settings_changed() -> void:
	_apply_graphics()
	if _in_settings:
		if _settings_page == 2:
			show_settings2()
		else:
			show_settings()

func open_settings_from_pause() -> void:
	# v18: settings (graphics + key mapping + audio) from the ESC pause menu
	_settings_from_pause = true
	if pause_menu != null:
		pause_menu.panel.visible = false
		if pause_menu.ctrl_panel != null:
			pause_menu.ctrl_panel.visible = false
	show_settings()

func _settings_back() -> void:
	if _settings_from_pause:
		_settings_from_pause = false
		_in_settings = false
		awaiting_action = ""
		_clear_ui()
		if pause_menu != null:
			pause_menu.panel.visible = true
			if pause_menu.ctrl_panel != null:
				pause_menu.ctrl_panel.visible = false
		return
	show_menu()

func show_menu() -> void:
	_set_art("res://assets/art/keyart_menu.jpg", 0.70)
	_in_settings = false
	_in_charselect = false
	awaiting_action = ""
	_clear_ui()
	if ending != null:
		ending.queue_free()
		ending = null
	if game != null:
		game.queue_free()
		game = null
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	_build_main_menu()

func _lab(text: String, pos: Vector2, size: Vector2, fsize: int, col: Color, align: int = HORIZONTAL_ALIGNMENT_LEFT) -> Label:
	var l := Label.new()
	l.text = text
	l.position = pos
	l.size = size
	l.horizontal_alignment = align
	l.add_theme_font_size_override("font_size", fsize)
	l.add_theme_color_override("font_color", col)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui.add_child(l)
	return l

func _btn(text: String, pos: Vector2, size: Vector2, fsize: int, cb: Callable) -> Button:
	var b := Button.new()
	b.text = text
	b.position = pos
	b.size = size
	b.add_theme_font_size_override("font_size", fsize)
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.13, 0.14, 0.20)
	sb.border_color = Color(0.88, 0.22, 0.27)
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(8)
	b.add_theme_stylebox_override("normal", sb)
	var sh := StyleBoxFlat.new()
	sh.bg_color = Color(0.22, 0.16, 0.18)
	sh.border_color = Color(1.0, 0.45, 0.4)
	sh.set_border_width_all(2)
	sh.set_corner_radius_all(8)
	b.add_theme_stylebox_override("hover", sh)
	b.pressed.connect(cb)
	ui.add_child(b)
	return b

func _build_main_menu() -> void:
	var bg := ColorRect.new()
	bg.color = Color(0.030, 0.032, 0.050)
	bg.position = Vector2.ZERO
	bg.size = Vector2(1280, 720)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui.add_child(bg)
	if art_rect != null and art_rect.visible:
		bg.color = Color(0.01, 0.012, 0.02, 0.30)   # v21: key art shows through, just slightly darkened

	var art := Control.new()
	art.position = Vector2(815, 70)
	art.size = Vector2(420, 470)
	art.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui.add_child(art)
	art.draw.connect(_draw_scoop_art.bind(art))
	art.queue_redraw()
	if art_rect != null and art_rect.visible:
		art.visible = false                           # v21: no flat cartoon logo over the key art

	_lab("MR. SCOOPS", Vector2(84, 66), Vector2(720, 100), 88, Color(0.99, 0.96, 0.88))
	_lab("THE LAST SCOOP", Vector2(90, 176), Vector2(700, 50), 40, Color(1.0, 0.82, 0.4))
	_lab("CHILLBITE FACTORY — NIGHT SHIFT", Vector2(92, 236), Vector2(700, 24), 17, Color(0.62, 0.68, 0.78))
	_lab("1-4 players  ·  first-person co-op horror  ·  a Devour-style shift", Vector2(92, 262), Vector2(700, 22), 15, Color(0.45, 0.5, 0.6))

	_btn("START SHIFT  (SOLO)", Vector2(90, 318), Vector2(286, 56), 23, func(): _play_intro(show_charselect))
	_btn("HOST CO-OP 4P", Vector2(386, 318), Vector2(186, 56), 19, _on_host_pressed)
	_btn("JOIN CO-OP", Vector2(582, 318), Vector2(150, 56), 19, _on_join_pressed)
	ip_edit = LineEdit.new()
	ip_edit.position = Vector2(742, 326)
	ip_edit.size = Vector2(170, 40)
	ip_edit.placeholder_text = "host IP"
	ip_edit.text = "127.0.0.1"
	ip_edit.add_theme_font_size_override("font_size", 16)
	ui.add_child(ip_edit)
	net_status_label = _lab("", Vector2(90, 382), Vector2(820, 26), 15, Color(0.72, 0.82, 0.92))
	_btn("HOW TO PLAY", Vector2(90, 412), Vector2(122, 44), 15, show_guide)
	_btn("SETTINGS", Vector2(214, 412), Vector2(122, 44), 15, show_settings)
	_btn("RECORDS", Vector2(338, 412), Vector2(132, 44), 15, show_profile)
	_btn("QUIT", Vector2(90, 460), Vector2(380, 44), 19, func(): get_tree().quit())

	_lab("WASD — move\nSHIFT — sprint (makes noise!)\nE — interact  ·  Q — ability  ·  LMB — swing sword  ·  F — flashlight  ·  V — third person\nESC — pause menu (resume / restart / quit)  ·  C or CTRL — crouch  ·  E — sit on chairs  (keys are remappable in SETTINGS)",
		Vector2(90, 516), Vector2(700, 118), 16, Color(0.82, 0.86, 0.92))
	_lab("Find the formula → collect 3 ingredients → restart the line → set the TRAP → ring the BELL → PULL THE LEVER when he reaches the intake.",
		Vector2(90, 640), Vector2(1100, 30), 16, Color(1.0, 0.75, 0.5))
	_lab("He is listening.", Vector2(90, 676), Vector2(400, 24), 15, Color(0.55, 0.6, 0.7))

func _draw_scoop_art(c: Control) -> void:
	var cx := 200.0
	c.draw_colored_polygon(PackedVector2Array([Vector2(cx - 78, 258), Vector2(cx + 78, 258), Vector2(cx, 448)]), Color(0.80, 0.62, 0.38))
	c.draw_circle(Vector2(cx, 252), 80.0, Color(0.96, 0.90, 0.76))
	c.draw_circle(Vector2(cx - 52, 186), 62.0, Color(0.93, 0.50, 0.60))
	c.draw_circle(Vector2(cx + 52, 186), 62.0, Color(0.33, 0.19, 0.11))
	c.draw_circle(Vector2(cx, 108), 66.0, Color(0.96, 0.90, 0.76))
	c.draw_circle(Vector2(cx + 6, 50), 15.0, Color(0.78, 0.07, 0.12))
	c.draw_circle(Vector2(cx - 22, 94), 9.0, Color(0.33, 0.19, 0.11))
	c.draw_circle(Vector2(cx + 26, 94), 9.0, Color(1.0, 0.55, 0.70))
	c.draw_arc(Vector2(cx, 118), 26.0, 0.25, PI - 0.25, 16, Color(0.22, 0.1, 0.1), 5.0)
	c.draw_circle(Vector2(cx, 34), 5.0, Color(0.3, 0.25, 0.2))

func _row_btn(y: float, label: String, value: String, cb: Callable) -> void:
	_lab(label, Vector2(60, y + 9), Vector2(320, 24), 17, Color(0.86, 0.89, 0.94))
	_btn(value, Vector2(390, y), Vector2(280, 38), 16, cb)

func _on_bind_pressed(act_id: String) -> void:
	awaiting_action = act_id
	show_settings()

func _input(event: InputEvent) -> void:
	if awaiting_action == "":
		if _settings_from_pause and event is InputEventKey and event.pressed and not event.echo and event.physical_keycode == KEY_ESCAPE:
			_settings_back()
			get_viewport().set_input_as_handled()
		return
	if event is InputEventKey and event.pressed and not event.echo:
		if event.physical_keycode == KEY_ESCAPE:
			awaiting_action = ""
			show_settings()
		else:
			var act := awaiting_action
			awaiting_action = ""
			Settings.set_binding(act, event.physical_keycode)
			show_settings()
		get_viewport().set_input_as_handled()
	elif event is InputEventMouseButton and event.pressed:
		var act2 := awaiting_action
		awaiting_action = ""
		Settings.set_binding(act2, -event.button_index)
		show_settings()
		get_viewport().set_input_as_handled()

func show_settings() -> void:
	_in_settings = true
	_settings_page = 1
	_clear_ui()
	var bg := ColorRect.new()
	bg.color = Color(0.030, 0.032, 0.050)
	bg.position = Vector2.ZERO
	bg.size = Vector2(1280, 720)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui.add_child(bg)
	_lab("SETTINGS", Vector2(60, 28), Vector2(600, 56), 44, Color(0.99, 0.96, 0.88))
	_lab("CHILLBITE — OPTIONS", Vector2(62, 84), Vector2(500, 22), 14, Color(0.62, 0.68, 0.78))

	# ---------------- GRAPHICS ----------------
	_lab("GRAPHICS", Vector2(60, 120), Vector2(400, 26), 20, Color(1.0, 0.82, 0.4))
	_row_btn(158.0, "Quality preset", str(Settings.PRESET_NAMES[Settings.graphics_preset]), func(): Settings.cycle_preset())
	_row_btn(206.0, "Display mode", "Fullscreen" if Settings.fullscreen else "Windowed", func(): Settings.toggle_fullscreen())
	_row_btn(254.0, "V-Sync", "On" if Settings.vsync else "Off", func(): Settings.toggle_vsync())
	_row_btn(302.0, "Render scale", "%d%%" % int(round(Settings.render_scale * 100.0)), func(): Settings.cycle_scale())
	_row_btn(350.0, "Field of view", "%d°" % int(Settings.fov), func(): Settings.cycle_fov())

	# ---------------- FPS ----------------
	_lab("FPS", Vector2(60, 412), Vector2(400, 26), 20, Color(1.0, 0.82, 0.4))
	settings_live = _lab("Current: -- FPS", Vector2(60, 448), Vector2(320, 26), 18, Color(0.72, 1.0, 0.78))
	_row_btn(482.0, "FPS limit", ("Unlimited" if Settings.fps_limit == 0 else str(Settings.fps_limit)), func(): Settings.cycle_fps())
	_row_btn(530.0, "FPS counter", "On" if Settings.show_fps else "Off", func(): Settings.toggle_show_fps())
	_lab("Low = no shadows, no glow, light fog.\nMedium = shadows + glow.  High = + SSAO.", Vector2(60, 590), Vector2(560, 60), 14, Color(0.55, 0.6, 0.7))

	# ---------------- KEY MAPPING ----------------
	_lab("KEY MAPPING", Vector2(650, 120), Vector2(500, 26), 20, Color(1.0, 0.82, 0.4))
	_lab("Click a key, then press the new key or mouse button. ESC cancels.", Vector2(650, 150), Vector2(580, 22), 13, Color(0.55, 0.6, 0.7))
	var y := 182.0
	for a in Settings.ACTIONS:
		var id: String = a["id"]
		_lab(str(a["label"]), Vector2(650, y + 8), Vector2(290, 24), 16, Color(0.86, 0.89, 0.94))
		var code: int = int(Settings.bindings.get(id, a["default"]))
		var txt: String = "press a key..." if awaiting_action == id else Settings.code_label(code)
		var b := _btn(txt, Vector2(950, y), Vector2(260, 36), 16, _on_bind_pressed.bind(id))
		if awaiting_action == id:
			b.add_theme_color_override("font_color", Color(1.0, 0.85, 0.4))
		y += 42.0

	_btn("RESET KEYS", Vector2(650, 660), Vector2(220, 42), 16, func(): Settings.reset_bindings())
	_btn("AUDIO / INPUT →", Vector2(880, 660), Vector2(150, 42), 15, show_settings2)
	_btn("BACK", Vector2(1040, 660), Vector2(170, 42), 18, _settings_back)


func _play_intro(next: Callable) -> void:
	# v15: story cutscene before the first shift (once per run, skippable)
	if intro_seen or not ResourceLoader.exists("res://assets/intro/intro_story.ogv"):
		next.call()
		return
	intro_seen = true
	var ip = load("res://scripts/intro_player.gd").new()
	add_child(ip)
	ip.finished.connect(func():
		ip.queue_free()
		next.call())

func show_charselect() -> void:
	_set_art("res://assets/art/bg_charselect.jpg", 0.42)
	_in_settings = false
	_in_charselect = true
	awaiting_action = ""
	_clear_ui()
	if ending != null:
		ending.queue_free()
		ending = null
	if game != null:
		game.queue_free()
		game = null
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE

	var bg := ColorRect.new()
	bg.color = Color(0.030, 0.032, 0.050)
	bg.position = Vector2.ZERO
	bg.size = Vector2(1280, 720)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui.add_child(bg)

	_lab("CHOOSE YOUR CREW" if not Net.active() else "CO-OP LOBBY — CHOOSE YOUR CREW", Vector2(60, 28), Vector2(1000, 54), 40, Color(0.99, 0.96, 0.88))
	_lab("Every character can finish the shift alone — the ability is a bonus.   (portraits: reference sheets)", Vector2(64, 84), Vector2(1100, 24), 15, Color(0.6, 0.66, 0.76))

	var card_w := 566.0
	var card_h := 258.0
	for i in Cfg.CHARACTERS.size():
		var c: Dictionary = Cfg.CHARACTERS[i]
		var col := i % 2
		var row := int(i / 2)
		var cp := Vector2(60 + col * 594, 104 + row * 272)
		var b := _btn("", cp, Vector2(card_w, card_h), 18, func(): _choose_char(i))
		# portrait art from the character reference sheets
		var tex: Texture2D = load("res://assets/portraits/%s.png" % c["id"])
		if tex != null:
			var tr := TextureRect.new()
			tr.texture = tex
			tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
			tr.position = Vector2(10, 10)
			tr.size = Vector2(150, card_h - 20)
			tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
			b.add_child(tr)
		var nl := Label.new()
		nl.text = "%d  ·  %s" % [i + 1, c["name"]]
		nl.position = Vector2(172, 12)
		nl.size = Vector2(card_w - 180, 36)
		nl.add_theme_font_size_override("font_size", 26)
		nl.add_theme_color_override("font_color", Color(0.99, 0.96, 0.88))
		nl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		b.add_child(nl)
		var fl := Label.new()
		fl.text = str(c["flavor"])
		fl.position = Vector2(174, 48)
		fl.size = Vector2(card_w - 180, 22)
		fl.add_theme_font_size_override("font_size", 14)
		fl.add_theme_color_override("font_color", Color(0.62, 0.68, 0.78))
		fl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		b.add_child(fl)
		var al := Label.new()
		al.text = "ABILITY: " + str(c["ability"])
		al.position = Vector2(172, 74)
		al.size = Vector2(card_w - 180, 28)
		al.add_theme_font_size_override("font_size", 19)
		al.add_theme_color_override("font_color", Color(1.0, 0.82, 0.4))
		al.mouse_filter = Control.MOUSE_FILTER_IGNORE
		b.add_child(al)
		var dl := Label.new()
		dl.text = _wrap2(str(c["desc"]), 46)
		dl.position = Vector2(172, 106)
		dl.size = Vector2(card_w - 184, 90)
		dl.add_theme_font_size_override("font_size", 15)
		dl.add_theme_color_override("font_color", Color(0.85, 0.88, 0.94))
		dl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		b.add_child(dl)
		var cl := Label.new()
		cl.text = "Cooldown %ds" % int(c.get("cooldown", 20))
		cl.position = Vector2(172, card_h - 34)
		cl.size = Vector2(card_w - 180, 22)
		cl.add_theme_font_size_override("font_size", 13)
		cl.add_theme_color_override("font_color", Color(0.55, 0.6, 0.7))
		cl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		b.add_child(cl)

	_btn("← BACK", Vector2(60, 652), Vector2(200, 46), 18, _leave_lobby_and_menu)
	if Net.active():
		_net_lobby_ui()

func _net_lobby_ui() -> void:
	var txt := ""
	if Net.is_host():
		txt += "HOSTING on UDP %d — share your LAN IP.  " % Net.PORT
	else:
		txt += "CONNECTED to host.  "
	txt += "Players: %d/%d" % [Net.players.size(), Net.MAX_PLAYERS]
	var y := 652.0
	var sl := _lab(txt, Vector2(280, y), Vector2(560, 24), 16, Color(0.75, 0.85, 0.95))
	y += 22
	for pid in Net.players:
		var ci: int = int(Net.players[pid])
		var nm := "(choosing...)" if ci < 0 else str(Cfg.CHARACTERS[ci]["name"])
		var tag := "  <- you" if pid == Net.my_id() else ""
		_lab("  · Player %d — %s%s" % [pid, nm, tag], Vector2(280, y), Vector2(560, 20), 15, Color(0.86, 0.9, 0.96))
		y += 20
		if y > 716:
			break
	if Net.is_host():
		if Net.can_start():
			_btn("START CO-OP (%d)" % Net.players.size(), Vector2(880, 650), Vector2(330, 52), 22, func(): Net.start_game())
		else:
			_lab("waiting for every player to pick a character...", Vector2(880, 656), Vector2(340, 40), 15, Color(0.95, 0.8, 0.5))
	else:
		_lab("waiting for the host to start...", Vector2(880, 656), Vector2(340, 40), 15, Color(0.95, 0.8, 0.5))

func _leave_lobby_and_menu() -> void:
	if Net.active():
		Net.leave()
	show_menu()

func _choose_char(i: int) -> void:
	if Net.active():
		Net.set_my_char(i)
		show_charselect()
		return
	_show_loading_cover()
	await get_tree().process_frame
	await get_tree().process_frame
	start_game(i)

func _show_loading_cover() -> void:
	_set_art("res://assets/art/bg_loading.jpg", 0.50)
	_clear_ui()
	var bg := ColorRect.new()
	bg.color = Color(0.020, 0.021, 0.032)
	bg.position = Vector2.ZERO
	bg.size = Vector2(1280, 720)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui.add_child(bg)
	_lab("ENTERING THE PLANT…", Vector2(340, 320), Vector2(600, 52), 40, Color(0.99, 0.96, 0.88), HORIZONTAL_ALIGNMENT_CENTER)
	_lab("CHILLBITE — NIGHT SHIFT  ·  loading the factory", Vector2(340, 382), Vector2(600, 26), 16, Color(0.62, 0.68, 0.78), HORIZONTAL_ALIGNMENT_CENTER)

func _on_host_pressed() -> void:
	if Net.host(Net.PORT):
		Net.my_char = 0
		Net.set_my_char(0)
		show_charselect()
	else:
		if net_status_label != null:
			net_status_label.text = Net.last_error

func _on_join_pressed() -> void:
	var ip := ip_edit.text if ip_edit != null else "127.0.0.1"
	if net_status_label != null:
		net_status_label.text = "connecting to %s:%d ..." % [ip, Net.PORT]
	Net.join(ip, Net.PORT)

func _on_net_error(text: String) -> void:
	if net_status_label != null:
		net_status_label.text = "NET: " + text
	if _in_charselect and not Net.active():
		show_menu()
		if net_status_label != null:
			net_status_label.text = "NET: " + text

func _on_lobby_changed() -> void:
	if _in_charselect and Net.active():
		show_charselect()
	elif _in_charselect and not Net.active():
		show_menu()

func _on_net_game_started(chars: Dictionary) -> void:
	if pause_menu != null and pause_menu.open:
		pause_menu.close()
	get_tree().paused = false
	var ci: int = int(chars.get(Net.my_id(), Net.my_char))
	start_game(ci)

func _on_net_pause(v: bool) -> void:
	if pause_menu == null:
		return
	if Net.is_host():
		pause_menu.toggle_from_net()
	elif v:
		if not pause_menu.open:
			pause_menu.open_from_net()
	else:
		if pause_menu.open:
			pause_menu.close_silent()

func _on_net_restart() -> void:
	if pause_menu != null and pause_menu.open:
		pause_menu.close_silent()
	get_tree().paused = false
	start_game(int(Net.players.get(Net.my_id(), Net.my_char)))

func _wrap2(text: String, width: int) -> String:
	var words := text.split(" ")
	var l1 := ""
	var l2 := ""
	for w in words:
		if l1.length() + w.length() + 1 <= width:
			l1 = (l1 + " " + w).strip_edges()
		else:
			l2 = (l2 + " " + w).strip_edges()
	return l1 + "\n" + l2

func start_game(idx: int) -> void:
	_set_art("")
	_in_settings = false
	awaiting_action = ""
	_clear_ui()
	if ending != null:
		ending.queue_free()
		ending = null
	if game != null:
		game.queue_free()
		game = null
	game = GameScript.new()
	game.main = self
	game.char_index = idx
	add_child(game)
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

func _on_ending_finished() -> void:
	print("[main] ending finished -> back to menu")
	show_menu()

# ---------------------------------------------------------------------------
# v16: shared page background + HOW TO PLAY / RECORDS / AUDIO & INPUT pages
# ---------------------------------------------------------------------------
func _page_bg() -> void:
	var bg := ColorRect.new()
	bg.color = Color(0.030, 0.032, 0.050)
	bg.position = Vector2.ZERO
	bg.size = Vector2(1280, 720)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui.add_child(bg)

func show_guide(first_time: bool = false) -> void:
	_in_settings = false
	_clear_ui()
	_page_bg()
	_lab("WELCOME TO THE NIGHT SHIFT" if first_time else "HOW TO PLAY", Vector2(60, 22), Vector2(900, 54), 42, Color(0.99, 0.96, 0.88))
	_lab("CHILLBITE — FIELD MANUAL", Vector2(62, 76), Vector2(500, 22), 14, Color(0.62, 0.68, 0.78))
	# CONTROLS
	var lines := PackedStringArray()
	for a in Settings.ACTIONS:
		var id: String = a["id"]
		lines.append("%s — %s" % [Settings.code_label(int(Settings.bindings.get(id, a["default"]))), str(a["label"])])
	lines.append("Mouse — Look")
	lines.append("ESC — Pause menu")
	lines.append("C / CTRL — Crouch (quiet)")
	lines.append("E on a chair — Sit / Stand")
	_lab("CONTROLS", Vector2(60, 112), Vector2(300, 26), 20, Color(1.0, 0.82, 0.4))
	_lab("\n".join(lines), Vector2(60, 144), Vector2(360, 470), 15, Color(0.86, 0.89, 0.94))
	# THE PLAN
	_lab("THE PLAN", Vector2(450, 112), Vector2(300, 26), 20, Color(1.0, 0.82, 0.4))
	_lab("1. Find the CHILLBITE formula book — STORAGE\n2. Collect SPECIAL MILK (STORAGE), THICK CHOCOLATE (PANTRY), COOLING CORE (COOLER)\n3. Restart the line: transfer pipes (PIPE ROOM) · FUSE (BREAK ROOM) · MAIN POWER (CONTROL ROOM) · cooling unit (COOLER)\n4. Set the machine to STANDBY — PRODUCTION HALL\n5. Open the intake HATCH · ring the BELL · pull the LEVER while Mr. Scoops is close — the hopper takes him.\n\n5 GOLDEN SCOOPS are hidden around the plant.\n\nYou start in the SAFE ROOM outside the plant — press E on the red gate when you are ready. That is when the shift — and Mr. Scoops — begins.", Vector2(450, 144), Vector2(390, 470), 15, Color(0.86, 0.89, 0.94))
	# RULES + ABOUT
	_lab("RULES & TIPS", Vector2(870, 112), Vector2(300, 26), 20, Color(1.0, 0.82, 0.4))
	_lab("Mr. Scoops hunts by SIGHT and SOUND.\nSprint = loud (13 m). Walk = 4.5 m. Crouch = 1.2 m.\nTorch ON = easier to spot — press F to switch it off and hide.\nAfter a kill he feeds (FEAST) and forgets you for a while.\nHUNTER MODE: he sprints the halls, lights stutter and his footsteps echo everywhere.\nLure him with noise; the Spirit Blade stuns him once.\nCo-op: 1-4 players on one LAN (UDP 7777).", Vector2(870, 144), Vector2(370, 330), 14, Color(0.86, 0.89, 0.94))
	_lab("ABOUT", Vector2(870, 410), Vector2(300, 26), 20, Color(1.0, 0.82, 0.4))
	_lab("Local game — no account, no telemetry, nothing leaves your PC. Records and settings are saved on this computer. Made with Godot 4.8 + Blender 5.3.", Vector2(870, 442), Vector2(370, 140), 14, Color(0.82, 0.86, 0.92))
	_btn("START" if first_time else "BACK", Vector2(1040, 656), Vector2(180, 46), 19, func():
		if first_time:
			Profile.mark_seen()
		show_menu())
	_wrap_all_labels()

func show_profile() -> void:
	_in_settings = false
	_clear_ui()
	_page_bg()
	_lab("RECORDS", Vector2(60, 26), Vector2(600, 56), 44, Color(0.99, 0.96, 0.88))
	_lab("LOCAL PROFILE — saved on this computer", Vector2(62, 82), Vector2(600, 22), 14, Color(0.62, 0.68, 0.78))
	_lab("Shifts completed             %d\nCo-op shifts completed     %d\nBest shift (solo)          %s\nBest shift (co-op)         %s\nTimes Mr. Scoops got you   %d\nBest golden scoops (of 5)  %d" % [
		Profile.runs, Profile.coop_runs, Profile.fmt_time(Profile.best_time), Profile.fmt_time(Profile.best_time_coop), Profile.total_deaths, Profile.golden_best],
		Vector2(60, 140), Vector2(560, 300), 19, Color(0.88, 0.91, 0.96))
	if Profile.runs == 0:
		_lab("No completed shift yet — finish the plant to put a record here.", Vector2(60, 420), Vector2(560, 30), 16, Color(1.0, 0.75, 0.5))
	_lab("ACHIEVEMENTS", Vector2(660, 140), Vector2(400, 28), 20, Color(1.0, 0.82, 0.4))
	var lines: Array = []
	var got := 0
	for k in Profile.ACH_ORDER:
		var on: bool = bool(Profile.ach.get(k, false))
		if on:
			got += 1
		lines.append(("[x] " if on else "[ ] ") + str(Profile.ACH_NAMES[k][0]) + " — " + str(Profile.ACH_NAMES[k][1]))
	_lab("%d / %d unlocked\n\n%s" % [got, Profile.ACH_ORDER.size(), "\n".join(lines)], Vector2(660, 178), Vector2(560, 360), 16, Color(0.86, 0.89, 0.94))
	_btn("BACK", Vector2(1040, 656), Vector2(180, 46), 19, show_menu)
	_wrap_all_labels()

func show_settings2() -> void:
	_in_settings = true
	_settings_page = 2
	_clear_ui()
	_page_bg()
	_lab("AUDIO · INPUT · ACCESSIBILITY", Vector2(60, 26), Vector2(1000, 56), 40, Color(0.99, 0.96, 0.88))
	_lab("CHILLBITE — OPTIONS (page 2)", Vector2(62, 82), Vector2(500, 22), 14, Color(0.62, 0.68, 0.78))
	_row_btn(150.0, "Master volume", "%d%%" % int(round(Settings.master_volume * 100.0)), func(): Settings.cycle_volume(); show_settings2())
	_row_btn(200.0, "Mouse sensitivity", "x %.2f" % Settings.mouse_sens, func(): Settings.cycle_sens(); show_settings2())
	_row_btn(250.0, "Screen shake", "%d%%" % int(round(Settings.shake_scale * 100.0)), func(): Settings.cycle_shake(); show_settings2())
	_lab("Screen shake 0% is the accessibility option for motion-sensitive players.\nMouse sensitivity scales the look speed. Master volume applies instantly.", Vector2(60, 310), Vector2(760, 70), 15, Color(0.58, 0.63, 0.72))
	_btn("RESET ALL TO DEFAULTS", Vector2(60, 400), Vector2(300, 44), 17, func():
		Settings.reset_defaults()
		show_settings2())
	_btn("BACK", Vector2(1040, 656), Vector2(180, 46), 19, show_settings)
	_wrap_all_labels()

func _wrap_all_labels() -> void:
	for c in ui.get_children():
		if c is Label:
			(c as Label).autowrap_mode = TextServer.AUTOWRAP_WORD_SMART

# v21: generated art backdrops (Higgsfield key art + concept art) behind the main menu / character select / loading cover
func _set_art(path: String, dim: float = 0.6) -> void:
	if art_rect == null:
		return
	if path == "" or not ResourceLoader.exists(path):
		art_rect.visible = false
		return
	art_rect.texture = load(path)
	art_rect.modulate = Color(dim, dim, minf(1.0, dim * 1.08), 1.0)
	art_rect.visible = true
