extends Node3D
## Ending cinematic: slip -> fall into machine -> 3 flavours -> celebration -> credits -> QC scene.

signal finished

var game = null
var main = null
var ui: CanvasLayer
var sub_label: Label
var big_label: Label
var fade: ColorRect
var cam: Camera3D
var stage: Node3D

func start() -> void:
	_build_ui()
	cam = Camera3D.new()
	cam.fov = 68.0
	add_child(cam)
	cam.current = true
	await get_tree().process_frame
	await _seq_fall()
	await _seq_celebration()
	await _seq_credits()
	await _seq_qc()
	await _finish()

func _build_ui() -> void:
	ui = CanvasLayer.new()
	ui.layer = 20
	add_child(ui)

	fade = ColorRect.new()
	fade.color = Color(0, 0, 0, 1)
	fade.position = Vector2.ZERO
	fade.size = Vector2(1280, 720)
	fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui.add_child(fade)
	fade.modulate.a = 0.0

	sub_label = Label.new()
	sub_label.text = ""
	sub_label.position = Vector2(140, 606)
	sub_label.size = Vector2(1000, 44)
	sub_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sub_label.add_theme_font_size_override("font_size", 24)
	sub_label.add_theme_color_override("font_color", Color(1.0, 0.95, 0.85))
	sub_label.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.9))
	sub_label.add_theme_constant_override("outline_size", 6)
	sub_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	sub_label.visible = false
	ui.add_child(sub_label)

	big_label = Label.new()
	big_label.text = ""
	big_label.position = Vector2(140, 270)
	big_label.size = Vector2(1000, 180)
	big_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	big_label.add_theme_font_size_override("font_size", 54)
	big_label.add_theme_color_override("font_color", Color(1.0, 0.85, 0.45))
	big_label.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.9))
	big_label.add_theme_constant_override("outline_size", 8)
	big_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	big_label.visible = false
	ui.add_child(big_label)

func _wait(t: float) -> void:
	await get_tree().create_timer(t).timeout

func _say_now(text: String) -> void:
	sub_label.text = text
	sub_label.visible = true

func _seq_fall() -> void:
	game.hud.visible = false
	var hx: float = game.hopper_world_pos.x
	var hz: float = game.hopper_world_pos.z
	var sc = game.scoops
	sc.set_physics_process(false)
	sc.stun_t = 0.0

	cam.global_position = Vector3(hx - 6.5, 2.6, hz + 5.5)
	cam.look_at(Vector3(hx, 1.8, hz), Vector3.UP)

	var tin := create_tween()
	tin.tween_property(fade, "modulate:a", 0.0, 0.5)
	await _wait(0.7)

	# 1) leap
	_say_now("Mr. Scoops leaps at the last player!")
	var tl := create_tween()
	tl.tween_property(sc, "global_position", Vector3(hx, 0.9, hz + 2.4), 0.6)
	await _wait(0.75)

	# 2) slip
	_say_now("...he slips on his own melted ice cream!")
	var ts := create_tween()
	ts.tween_property(sc.model, "rotation:x", deg_to_rad(-80.0), 0.35)
	await _wait(0.55)

	# 3) fall into the hopper
	_say_now('"Wait! I am not ready yet!"')
	var tf := create_tween()
	tf.set_parallel(true)
	tf.tween_property(sc, "global_position", Vector3(hx, -0.3, hz - 0.2), 0.55).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tf.tween_property(sc.model, "scale", Vector3(0.45, 0.45, 0.45), 0.55)
	await _wait(0.65)
	sc.visible = false
	sub_label.visible = false

	# 4) silence
	await _wait(1.2)

	# 5) machine shakes
	_say_now("...")
	await _wait(0.5)
	var mr = game.machine_root
	var base_pos: Vector3 = mr.position
	for i in 12:
		mr.position = base_pos + Vector3(randf_range(-0.06, 0.06), 0, randf_range(-0.06, 0.06))
		await _wait(0.05)
	mr.position = base_pos

	# 6) muffled voice
	_say_now('"Hey! It is freezing in here!"')
	await _wait(1.7)

	# 7) machine lights up green
	game.machine_glow.light_energy = 2.2
	_say_now("The machine hums... it is producing!")
	await _wait(1.4)

	# 8) three flavours pop out with CHILLBITE labels
	var flavors := [["VANILLA", Cfg.C_CREAM], ["CHOCOLATE", Cfg.C_CHOCOLATE], ["STRAWBERRY", Cfg.C_STRAWBERRY]]
	for i in 3:
		var cup := Cfg.cyl(self, 0.26, 0.2, 0.5, Vector3(hx, 0.6, hz + 0.9), flavors[i][1])
		var lbl := Label3D.new()
		lbl.text = "CHILLBITE " + str(flavors[i][0])
		lbl.font_size = 40
		lbl.pixel_size = 0.004
		lbl.modulate = Color(1, 1, 1)
		lbl.position = Vector3(hx, 0.6, hz + 0.9)
		add_child(lbl)
		var tt := create_tween()
		tt.set_parallel(true)
		tt.tween_property(cup, "position", Vector3(hx + (i - 1) * 1.7, 0.55, hz + 2.2), 0.6)
		tt.tween_property(lbl, "position", Vector3(hx + (i - 1) * 1.7, 1.3, hz + 2.2), 0.6)
		await _wait(0.25)
	await _wait(0.6)

	# 9) mission complete
	big_label.text = "MISSION COMPLETE"
	big_label.visible = true
	sub_label.text = "THE LAST SCOOP — CHILLBITE: The taste of victory."
	sub_label.visible = true
	await Cfg.snap("05_ending_complete")
	await _wait(2.6)
	big_label.visible = false
	sub_label.visible = false

	var tout := create_tween()
	tout.tween_property(fade, "modulate:a", 1.0, 0.6)
	await _wait(0.7)

func _seq_celebration() -> void:
	game.visible = false
	stage = Node3D.new()
	add_child(stage)
	var ox := 300.0

	Cfg.box(stage, Vector3(14, 0.2, 14), Vector3(ox, -0.1, 0), Color(0.14, 0.12, 0.1))
	Cfg.box(stage, Vector3(14, 4, 0.3), Vector3(ox, 2, -4.5), Color(0.30, 0.24, 0.18))
	Cfg.box(stage, Vector3(0.3, 4, 14), Vector3(ox - 6.5, 2, 0), Color(0.30, 0.24, 0.18))
	Cfg.box(stage, Vector3(0.3, 4, 14), Vector3(ox + 6.5, 2, 0), Color(0.30, 0.24, 0.18))
	Cfg.box(stage, Vector3(14, 0.2, 14), Vector3(ox, 4.0, 0), Color(0.22, 0.18, 0.14))
	Cfg.omni(stage, Vector3(ox, 3.4, 0), Color(1, 0.85, 0.6), 1.8, 18)

	# table
	Cfg.box(stage, Vector3(4.4, 0.15, 2.2), Vector3(ox, 0.9, 0), Color(0.55, 0.5, 0.45))
	for lx in [-1.8, 1.8]:
		for lz in [-0.8, 0.8]:
			Cfg.box(stage, Vector3(0.25, 0.9, 0.25), Vector3(ox + lx, 0.45, lz), Color(0.4, 0.35, 0.3))

	var seats := [
		[Vector3(ox - 1.5, 0, -1.6), 1.0], [Vector3(ox + 1.5, 0, -1.6), 1.0],
		[Vector3(ox - 1.5, 0, 1.6), -1.0], [Vector3(ox + 1.5, 0, 1.6), -1.0]
	]
	for i in 4:
		_make_friend(seats[i][0], i, seats[i][1])

	cam.global_position = Vector3(ox, 1.55, 4.6)
	cam.look_at(Vector3(ox, 1.05, 0), Vector3.UP)

	var t := create_tween()
	t.tween_property(fade, "modulate:a", 0.0, 0.5)
	await _wait(0.6)
	await Cfg.snap("06_celebration")

	_say_now("Don't you think this ice cream tastes a little... familiar?")
	await _wait(2.6)
	_say_now("Nah! It's delicious!")
	await _wait(1.7)
	_say_now("(someone steals his friend's cup)")
	await _wait(1.5)
	_say_now("Honestly... not bad at all!")
	await _wait(1.9)
	sub_label.visible = false

func _make_friend(pos: Vector3, idx: int, cupdir: float) -> void:
	var f := Node3D.new()
	stage.add_child(f)
	f.position = pos
	var ids := ["volt", "cryo", "echo", "cocoa"]
	# rigged Blender character (Idle clip), with the reference-sheet cutout as fallback
	var mdl: Node3D = Cfg.spawn_model("res://assets/models/%s.glb" % ids[idx], f, 1.74)
	if mdl != null:
		var ap: AnimationPlayer = Cfg.find_anim_player(mdl)
		if ap != null and ap.has_animation("Idle"):
			ap.get_animation("Idle").loop_mode = Animation.LOOP_LINEAR
			ap.play("Idle")
			ap.seek(float(idx) * 0.6, true)
		var d := Vector3(300.0 - pos.x, 0.0, -pos.z)
		mdl.rotation.y = atan2(-d.x, -d.z)
	else:
		var bmp := Sprite3D.new()
		bmp.texture = load("res://assets/sprites/%s_front.png" % ids[idx])
		bmp.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		bmp.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
		bmp.shaded = false
		bmp.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR
		bmp.pixel_size = 1.85 / 512.0
		bmp.position = Vector3(0, 0.95, 0)
		f.add_child(bmp)
	# chair pushed back, plus a CHILLBITE cup on the table in front
	Cfg.box(f, Vector3(0.52, 0.92, 0.06), Vector3(0, 0.46, -0.42 * cupdir), Color(0.3, 0.25, 0.2))
	Cfg.box(f, Vector3(0.52, 0.08, 0.5), Vector3(0, 0.44, -0.2 * cupdir), Color(0.3, 0.25, 0.2))
	var cup: Node3D = Cfg.spawn_prop("res://assets/models/item_chillbite.glb", stage, Vector3(pos.x, 0.975, pos.z + 0.72 * cupdir), 0.0)
	if cup == null:
		Cfg.cyl(f, 0.14, 0.11, 0.22, Vector3(0, 1.08, 0.72 * cupdir), Cfg.C_CREAM)

func _seq_credits() -> void:
	stage.visible = false
	var cr := Label.new()
	cr.text = "MR. SCOOPS\nTHE LAST SCOOP\n\nA CHILLBITE factory incident\n\n— — —\n\nGame design — The Last Scoop GDD\nIdea thread — the Mr. Scoops chat\nEngine — Godot 4.8\nArt · code · sound — procedural, one night shift\n\n— — —\n\nSTARRING\nMr. Scoops — The Melting Menace\nMina · Bruno · Sofi · Wally\n\n— — —\n\nCHILLBITE\n100% NATURAL — EXTRA FRESH!\n\nThanks for playing"
	cr.add_theme_font_size_override("font_size", 22)
	cr.add_theme_color_override("font_color", Color(0.9, 0.92, 1.0))
	cr.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	cr.position = Vector2(140, 760)
	cr.size = Vector2(1000, 1400)
	cr.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui.add_child(cr)
	var t := create_tween()
	t.tween_property(cr, "position:y", -900.0, 16.0)
	await _wait(2.2)
	await Cfg.snap("07_credits_start")
	await _wait(5.8)
	await Cfg.snap("08_credits_mid")
	await _wait(8.4)
	cr.queue_free()

func _seq_qc() -> void:
	var t0 := create_tween()
	t0.tween_property(fade, "modulate:a", 1.0, 0.4)
	await _wait(0.5)

	stage = Node3D.new()
	add_child(stage)
	var ox := 600.0

	# clean QC lab
	Cfg.box(stage, Vector3(14, 0.2, 12), Vector3(ox, -0.1, 0), Color(0.55, 0.57, 0.58))
	Cfg.box(stage, Vector3(14, 4.0, 0.3), Vector3(ox, 2.0, -4.0), Color(0.78, 0.80, 0.82))
	Cfg.box(stage, Vector3(14, 4.0, 0.3), Vector3(ox, 2.0, 4.0), Color(0.78, 0.80, 0.82))
	Cfg.box(stage, Vector3(0.3, 4.0, 12), Vector3(ox - 7.0, 2.0, 0), Color(0.78, 0.80, 0.82))
	Cfg.box(stage, Vector3(0.3, 4.0, 12), Vector3(ox + 7.0, 2.0, 0), Color(0.78, 0.80, 0.82))
	Cfg.box(stage, Vector3(14, 0.2, 12), Vector3(ox, 4.0, 0), Color(0.85, 0.86, 0.88))

	var lw1 = Cfg.omni(stage, Vector3(ox - 2.5, 3.4, 0), Color(0.95, 0.97, 1.0), 1.5, 16)
	var lw2 = Cfg.omni(stage, Vector3(ox + 2.5, 3.4, 0), Color(0.95, 0.97, 1.0), 1.5, 16)
	var lr1 = Cfg.omni(stage, Vector3(ox - 3.5, 3.2, -1.0), Color(1.0, 0.05, 0.05), 0.0, 22)
	var lr2 = Cfg.omni(stage, Vector3(ox + 3.5, 3.2, 1.0), Color(1.0, 0.05, 0.05), 0.0, 22)

	# conveyor belt
	Cfg.box(stage, Vector3(9.0, 0.22, 1.3), Vector3(ox, 0.95, -1.6), Color(0.25, 0.26, 0.28))
	Cfg.box(stage, Vector3(0.2, 0.95, 1.2), Vector3(ox - 4.0, 0.47, -1.6), Color(0.4, 0.42, 0.45))
	Cfg.box(stage, Vector3(0.2, 0.95, 1.2), Vector3(ox + 4.0, 0.47, -1.6), Color(0.4, 0.42, 0.45))

	# other cups on the belt
	for i in 5:
		if i == 2:
			continue
		Cfg.cyl(stage, 0.2, 0.16, 0.3, Vector3(ox - 3.2 + i * 1.6, 1.22, -1.6), [Cfg.C_CREAM, Cfg.C_CHOCOLATE, Cfg.C_STRAWBERRY][i % 3])

	# the suspect cup (held in front of the worker) — rim + swirl for real geometry
	var cup_grp := Node3D.new()
	stage.add_child(cup_grp)
	cup_grp.position = Vector3(ox, 1.32, -0.2)
	Cfg.cyl(cup_grp, 0.21, 0.165, 0.33, Vector3(0, 0, 0), Cfg.C_CREAM)
	Cfg.cyl(cup_grp, 0.235, 0.23, 0.028, Vector3(0, 0.17, 0), Color(0.97, 0.95, 0.9))
	var top := Cfg.sphere(cup_grp, 0.19, Vector3(0, 0.16, 0), Cfg.C_VANILLA)
	top.scale = Vector3(1.0, 0.7, 1.0)
	var swirl := Cfg.sphere(cup_grp, 0.085, Vector3(0.02, 0.28, 0.01), Cfg.C_VANILLA)
	swirl.scale = Vector3(1.0, 0.75, 1.0)
	var drizzle := Cfg.sphere(cup_grp, 0.045, Vector3(-0.05, 0.25, 0.08), Cfg.C_CHOCOLATE)
	drizzle.scale = Vector3(1.0, 0.5, 1.0)
	# the little chocolate eye (hidden, scale 0)
	var eye := Node3D.new()
	cup_grp.add_child(eye)
	eye.position = Vector3(0.03, 0.2, 0.17)
	eye.scale = Vector3(0.01, 0.01, 0.01)
	Cfg.sphere(eye, 0.085, Vector3.ZERO, Cfg.C_CHOCOLATE)
	Cfg.sphere(eye, 0.03, Vector3(0, 0, 0.06), Color(0.95, 0.95, 0.9), 0.6)
	Cfg.sphere(eye, 0.012, Vector3(0, 0, 0.085), Color(0.05, 0.05, 0.05))

	# worker — stands off to the right so he frames the shot instead of blocking it
	var worker := Node3D.new()
	stage.add_child(worker)
	worker.position = Vector3(ox + 1.45, 0, 0.85)
	worker.rotation_degrees = Vector3(0, -38, 0)
	Cfg.box(worker, Vector3(0.45, 0.7, 0.3), Vector3(0, 0.45, 0), Color(0.92, 0.93, 0.95))
	Cfg.cyl(worker, 0.26, 0.30, 0.75, Vector3(0, 1.15, 0), Color(0.92, 0.93, 0.95))
	Cfg.sphere(worker, 0.21, Vector3(0, 1.72, 0), Color(0.93, 0.79, 0.66))
	Cfg.cyl(worker, 0.09, 0.09, 0.6, Vector3(-0.3, 1.15, 0.1), Color(0.92, 0.93, 0.95))

	# inspection loupe (ring + handle) — replaces the floating black bar
	var tool := Node3D.new()
	stage.add_child(tool)
	tool.position = Vector3(ox + 0.55, 1.28, 0.42)
	var th := Cfg.cyl(tool, 0.013, 0.013, 0.16, Vector3(0.0, -0.09, 0.03), Color(0.25, 0.27, 0.30))
	th.rotation_degrees = Vector3(16, 0, 0)
	var tring := Cfg.cyl(tool, 0.075, 0.075, 0.016, Vector3(0.0, 0.0, 0.0), Color(0.52, 0.54, 0.58))
	tring.rotation_degrees = Vector3(90, 0, 0)
	var tlens := Cfg.cyl(tool, 0.06, 0.06, 0.010, Vector3(0.0, 0.0, 0.012), Color(0.80, 0.90, 1.0), 0.32)
	tlens.rotation_degrees = Vector3(90, 0, 0)

	# --- choreography ---
	cam.global_position = Vector3(ox + 3.2, 1.8, 3.4)
	cam.look_at(Vector3(ox, 1.2, -0.8), Vector3.UP)
	var t1 := create_tween()
	t1.tween_property(fade, "modulate:a", 0.0, 0.5)
	await _wait(0.6)
	_say_now("QUALITY CONTROL — CHILLBITE FACTORY — 04:13 AM")
	await _wait(2.2)

	var t2 := create_tween()
	t2.tween_property(cam, "global_position", Vector3(ox + 0.05, 1.56, 1.30), 2.0)
	await _wait(2.1)
	cam.look_at(Vector3(ox, 1.38, -0.2), Vector3.UP)

	_say_now("Hmm... this one looks weird.")
	await _wait(1.9)

	# the ice cream wiggles
	var tw := create_tween()
	tw.tween_property(top, "scale", Vector3(1.1, 0.8, 1.1), 0.25)
	tw.tween_property(top, "scale", Vector3(1.0, 0.7, 1.0), 0.25)
	await _wait(0.8)

	_say_now("Let me take a closer look...")
	var tl := create_tween()
	tl.tween_property(tool, "position", Vector3(ox + 0.30, 1.42, 0.16), 0.8)
	await _wait(0.9)

	# the eye opens
	eye.visible = true
	var te := create_tween()
	te.tween_property(eye, "scale", Vector3.ONE, 0.5).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	await _wait(0.55)
	await Cfg.snap("09_qc_eye")
	_say_now("W—what is that?!")
	await _wait(1.5)

	# recoil
	var tr := create_tween()
	tr.set_parallel(true)
	tr.tween_property(worker, "position", Vector3(ox + 2.3, 0, 1.5), 0.35)
	tr.tween_property(tool, "position", Vector3(ox + 0.9, 1.72, 0.85), 0.35)
	await _wait(0.45)

	# cup falls to the floor
	var tf := create_tween()
	tf.set_parallel(true)
	tf.tween_property(cup_grp, "position", Vector3(ox - 0.4, 0.2, 0.5), 0.5).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tf.tween_property(cup_grp, "rotation:x", deg_to_rad(70.0), 0.5)
	await _wait(0.7)

	_say_now("(he runs to the alarm panel and slams the button)")
	var tro := create_tween()
	tro.tween_property(worker, "position", Vector3(ox + 4.6, 0, 0.0), 0.7)
	await _wait(0.75)

	# ALARM
	lw1.light_energy = 0.0
	lw2.light_energy = 0.0
	for i in 5:
		lr1.light_energy = 2.2
		lr2.light_energy = 2.2
		await _wait(0.25)
		lr1.light_energy = 0.3
		lr2.light_energy = 0.3
		await _wait(0.25)
	_say_now("ATTENTION! SECURITY ALERT! Unauthorised sample detected in Quality Control!")
	await Cfg.snap("10_qc_alarm")
	await _wait(2.3)

	# back to the cup on the floor
	var tc := create_tween()
	tc.tween_property(cam, "global_position", Vector3(ox - 0.15, 0.8, 1.6), 1.4)
	await _wait(1.4)
	cam.look_at(Vector3(ox - 0.4, 0.28, 0.5), Vector3.UP)
	_say_now("One more scoop...")
	# eye blink
	var tb := create_tween()
	tb.tween_property(eye, "scale", Vector3(1, 0.08, 1), 0.15)
	tb.tween_property(eye, "scale", Vector3.ONE, 0.15)
	await _wait(2.2)

	# fade out to TO BE CONTINUED
	var tz := create_tween()
	tz.tween_property(fade, "modulate:a", 1.0, 0.6)
	await _wait(0.8)
	sub_label.visible = false
	big_label.text = "TO BE CONTINUED..."
	big_label.visible = true
	await Cfg.snap("11_to_be_continued")
	await _wait(2.3)
	big_label.text = "TO BE CONTINUED...\nTHE END IS JUST THE BEGINNING"
	await Cfg.snap("12_tbc_line2")
	await _wait(2.2)

func _finish() -> void:
	var t := create_tween()
	t.tween_property(fade, "modulate:a", 1.0, 0.3)
	await _wait(0.4)
	finished.emit()
