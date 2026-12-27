extends CharacterBody3D
## First-person controller: move, look, interact ray, one ability, downed state.

const HeroScript := preload("res://scripts/hero.gd")

var game = null

var cam: Camera3D
var cam3: Camera3D
var hero: Node3D
var hero_spr: Sprite3D
var hero_tex := {}
# --- rigged hero (Blender GLB: 18-bone skeleton + 8 animation clips, state machine below)
var hero_glb: Node3D = null
var hero_anim: AnimationPlayer = null
var hero_skel: Skeleton3D = null
var anim_state := "Idle"
var walk_nat := 3.2
var run_nat := 5.0
var _speed_now := 0.0
var _sprinting := false
var _turn_acc := 0.0
var _turn_cd := 0.0
var _last_yaw := 0.0
# --- first-person rigged tool + gloves (camera-space GLB, 5 bones, 5 clips)
var vm_glb: Node3D = null
var vm_anim: AnimationPlayer = null
var vm_state := "Idle"
var viewmodel: Node3D
var third_person := false
var head: Node3D
var flashlight: SpotLight3D
var flashlight_on := true
var fl_lens: MeshInstance3D = null
var vm_t := 0.0
const ANIME_CHAR_SHADER := preload("res://shaders/anime_char.gdshader")
const ANIME_OUTLINE_SHADER := preload("res://shaders/anime_outline.gdshader")
const VM_BASE_POS := Vector3(0.262, -0.212, -0.46)
const VM_BASE_ROT := Vector3(2.0, -9.0, -7.0)

var yaw := 0.0
var pitch := 0.0
var base_speed := 4.6
var sprint_speed := 6.6
var stamina := 100.0
var can_move := true
var downed := false
var dead := false
var down_timer := 0.0
var invuln := 0.0

var cur_target = null

var char_idx := 0
var cooldown := 20.0
var cd_left := 0.0
var radar_time := 0.0
var speed_boost_time := 0.0

var hp := 1
var max_hp := 3

var bob_t := 0.0
var noise_t := 0.0
# --- v13: crouch + sitting ---
var crouching := false
var sit := false
var cur_seat = null
var seat_node: Node3D = null
var capsule: CollisionShape3D = null

func _ready() -> void:
	collision_layer = 1
	collision_mask = 3

	var shape := CapsuleShape3D.new()
	shape.radius = 0.4
	shape.height = 1.8
	var cs := CollisionShape3D.new()
	cs.shape = shape
	cs.position = Vector3(0, 0.9, 0)
	add_child(cs)
	capsule = cs

	head = Node3D.new()
	head.position = Vector3(0, 1.62, 0)
	add_child(head)

	cam = Camera3D.new()
	cam.fov = Settings.fov
	cam.current = true
	head.add_child(cam)

	flashlight = SpotLight3D.new()
	flashlight.spot_range = 21.0
	flashlight.spot_angle = 26.0
	flashlight.spot_angle_attenuation = 1.35
	flashlight.light_energy = 3.0
	flashlight.light_color = Color(1.0, 0.95, 0.86)
	flashlight.position = Vector3(0.205, -0.185, -0.545)
	flashlight.shadow_enabled = true
	flashlight.light_volumetric_fog_energy = 2.2   # v12: visible beam in the volumetric haze
	cam.add_child(flashlight)

	# v17: handheld flashlight in one gloved hand (normal torch design)
	viewmodel = Node3D.new()
	var vm = viewmodel
	vm.position = Vector3(0.262, -0.212, -0.46)
	vm.rotation_degrees = Vector3(2.0, -9.0, -7.0)
	cam.add_child(vm)
	var body_c := Color(0.17, 0.18, 0.20)
	var head_c := Color(0.30, 0.31, 0.34)
	var rubber := Color(0.05, 0.05, 0.055)
	var glow_c := Color(1.0, 0.93, 0.78)
	# tube body + knurled grip rings + tail cap
	var tube := Cfg.cyl(vm, 0.021, 0.021, 0.19, Vector3(0.0, 0.0, 0.0), body_c)
	tube.rotation_degrees = Vector3(90, 0, 0)
	for ri in 4:
		var ring := Cfg.cyl(vm, 0.0235, 0.0235, 0.008, Vector3(0.0, 0.0, 0.02 + ri * 0.022), rubber)
		ring.rotation_degrees = Vector3(90, 0, 0)
	var tail := Cfg.cyl(vm, 0.023, 0.023, 0.022, Vector3(0.0, 0.0, 0.105), head_c)
	tail.rotation_degrees = Vector3(90, 0, 0)
	# flared head + bezel + lens
	var fl_head := Cfg.cyl(vm, 0.036, 0.023, 0.065, Vector3(0.0, 0.0, -0.125), head_c)
	fl_head.rotation_degrees = Vector3(90, 0, 0)
	var bezel := Cfg.cyl(vm, 0.0385, 0.0385, 0.018, Vector3(0.0, 0.0, -0.163), rubber)
	bezel.rotation_degrees = Vector3(90, 0, 0)
	fl_lens = Cfg.cyl(vm, 0.031, 0.031, 0.006, Vector3(0.0, 0.0, -0.172), glow_c, 1.6)
	fl_lens.rotation_degrees = Vector3(90, 0, 0)
	var acc_ring := Cfg.cyl(vm, 0.025, 0.025, 0.016, Vector3(0.0, 0.0, -0.095), Color(1.0, 0.62, 0.2), 0.8)
	acc_ring.rotation_degrees = Vector3(90, 0, 0)
	var fl_glow := Cfg.omni(vm, Vector3(0.0, 0.0, -0.2), glow_c, 0.55, 1.0)
	# side switch + pocket clip
	Cfg.box(vm, Vector3(0.012, 0.014, 0.03), Vector3(0.022, 0.006, -0.03), rubber)
	Cfg.box(vm, Vector3(0.006, 0.02, 0.085), Vector3(0.027, 0.018, 0.03), head_c)
	# gloved hand gripping the tube + forearm running off-screen
	var glove := Color(0.11, 0.105, 0.10)
	Cfg.box(vm, Vector3(0.085, 0.075, 0.095), Vector3(0.012, -0.045, 0.034), glove)
	for fi in 4:
		Cfg.box(vm, Vector3(0.019, 0.052, 0.017), Vector3(-0.024 + fi * 0.021, 0.012, 0.036), glove)
	var thumb := Cfg.box(vm, Vector3(0.02, 0.055, 0.02), Vector3(0.046, -0.004, 0.016), glove)
	thumb.rotation_degrees = Vector3(18, 0, -22)
	var cuff := Cfg.cyl(vm, 0.033, 0.040, 0.13, Vector3(0.028, -0.085, 0.115), Color(0.16, 0.17, 0.19))
	cuff.rotation_degrees = Vector3(62, 20, 0)
	# viewmodel lives on its own light layer: the flashlight doesn't blow it out,
	# a small dedicated fill light keeps it readable
	for c in vm.get_children():
		if c is GeometryInstance3D:
			c.layers = 2
			c.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	flashlight.light_cull_mask = 0xFFFFF & ~2
	var vml := OmniLight3D.new()
	vml.light_color = Color(0.85, 0.9, 1.0)
	vml.light_energy = 0.55
	vml.omni_range = 1.4
	vml.light_cull_mask = 2
	vml.position = Vector3(0.10, 0.02, -0.05)
	cam.add_child(vml)
	_setup_fp_viewmodel()

	# hero model (visible in third-person): rigged Blender GLB first, concept-art billboard fallback
	hero = Node3D.new()
	hero.visible = false
	add_child(hero)
	var hid: String = Cfg.CHARACTERS[char_idx]["id"]
	var hero_node: Node3D = Cfg.spawn_model("res://assets/models/%s.glb" % hid, hero, 1.9)
	if hero_node != null:
		hero_glb = hero_node
		_setup_hero_anim(hero_node)
		_upgrade_hero_look(hero_node)
		_apply_anime_look(hero_node)
	else:
		for k in ["front", "tq", "side", "back"]:
			hero_tex[k] = load("res://assets/sprites/%s_%s.png" % [hid, k])
		hero_spr = Sprite3D.new()
		hero_spr.texture = hero_tex["back"]
		hero_spr.billboard = BaseMaterial3D.BILLBOARD_FIXED_Y
		hero_spr.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
		hero_spr.shaded = false
		hero_spr.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR
		hero_spr.pixel_size = 1.9 / 512.0
		hero_spr.position.y = 0.95
		hero.add_child(hero_spr)

	cam3 = Camera3D.new()
	cam3.fov = Settings.fov
	cam3.position = Vector3(0, 2.2, 3.9)
	cam3.rotation_degrees = Vector3(-14, 0, 0)
	add_child(cam3)

	rotation.y = yaw
	head.rotation.x = pitch
	_last_yaw = yaw

# ================= rigged hero animation (Idle / Walk / Run / Start / Stop / Turn / Interact / Hit)
func _setup_hero_anim(node: Node3D) -> void:
	hero_anim = Cfg.find_anim_player(node)
	var sk: Array = node.find_children("*", "Skeleton3D", true, false)
	if sk.size() > 0:
		hero_skel = sk[0]
	if hero_anim == null:
		return
	for nm in ["Idle", "Walk", "Run"]:
		if hero_anim.has_animation(nm):
			hero_anim.get_animation(nm).loop_mode = Animation.LOOP_LINEAR
	hero_anim.speed_scale = 1.0
	hero_anim.play("Idle")
	_measure_strides(node)

func _measure_strides(node: Node3D) -> void:
	# stride length from the real foot bone travel: natural ground speed of a cycle = 2 steps / cycle time
	if hero_anim == null or hero_skel == null:
		return
	var fi: int = hero_skel.find_bone("Foot.L")
	if fi < 0:
		return
	var sc: float = node.scale.z
	for nm in ["Walk", "Run"]:
		if not hero_anim.has_animation(nm):
			continue
		var an: Animation = hero_anim.get_animation(nm)
		if an.length < 0.05:
			continue
		var lo := 1e9
		var hi := -1e9
		hero_anim.play(nm)
		for i in 25:
			hero_anim.seek(an.length * float(i) / 24.0, true)
			var pz: float = hero_skel.get_bone_global_pose(fi).origin.z
			lo = min(lo, pz)
			hi = max(hi, pz)
		var step: float = (hi - lo) * sc
		if step > 0.08:
			var nat: float = 2.0 * step / an.length
			if nm == "Walk":
				walk_nat = clamp(nat, 1.2, 6.0)
			else:
				run_nat = clamp(nat, 1.5, 9.0)
	hero_anim.play("Idle", 0.0)
	hero_anim.seek(0.0, true)

func play_hero_action(nm: String) -> void:
	if hero_anim == null or not hero_anim.has_animation(nm):
		return
	hero_anim.play(nm, 0.08)
	hero_anim.queue(anim_state)

func play_hit() -> void:
	if hero_anim == null or not hero_anim.has_animation("Hit"):
		return
	hero_anim.play("Hit", 0.05)
	if not downed:
		hero_anim.queue(anim_state)

func _update_hero(delta: float) -> void:
	var flat := Vector3(velocity.x, 0.0, velocity.z)
	_speed_now = flat.length()
	var moving: bool = _speed_now > 0.25 and is_on_floor() and not downed and not dead
	var want := "Idle"
	if moving:
		want = "Run" if (_sprinting and _speed_now > 5.2) or _speed_now > 5.6 else "Walk"
	if want != anim_state:
		var was_idle: bool = anim_state == "Idle"
		anim_state = want
		if hero_anim != null:
			if was_idle and want != "Idle" and hero_anim.has_animation("Start"):
				hero_anim.play("Start", 0.08)
				hero_anim.queue(want)
			elif want == "Idle" and hero_anim.has_animation("Stop"):
				hero_anim.play("Stop", 0.08)
				hero_anim.queue("Idle")
			else:
				hero_anim.play(anim_state, 0.18)
	if hero_anim != null:
		if anim_state != "Idle":
			var nat: float = walk_nat if anim_state == "Walk" else run_nat
			hero_anim.speed_scale = clamp(_speed_now / max(nat, 0.5), 0.55, 1.75)
		else:
			hero_anim.speed_scale = 1.0
	# direction change while moving -> Turn clip (third person only)
	_turn_cd = max(0.0, _turn_cd - delta)
	_turn_acc = max(0.0, _turn_acc - delta * 1.6)
	var dy: float = abs(angle_difference(_last_yaw, yaw))
	_last_yaw = yaw
	if moving and dy > 0.004:
		_turn_acc += dy
	if third_person and hero_anim != null and moving and _turn_cd <= 0.0 and _turn_acc > 0.55 and hero_anim.has_animation("Turn"):
		_turn_cd = 1.2
		_turn_acc = 0.0
		hero_anim.play("Turn", 0.08)
		hero_anim.queue(anim_state)

# ================= first-person viewmodel (rigged tool + gloved hands)
func _setup_fp_viewmodel() -> void:
	# v18.1: the procedural handheld flashlight + gloved hand IS the viewmodel now.
	# (the old Cryo-Scan GLB hid it and sat right in front of the light, blocking the beam)
	return
	var path := "res://assets/models/fp_cryo_scan.glb"
	if not ResourceLoader.exists(path):
		return
	var ps = load(path)
	if ps == null:
		return
	vm_glb = ps.instantiate()
	cam.add_child(vm_glb)
	# the procedural box viewmodel stays as a fallback (hidden); its node is kept for the sword child
	for c in viewmodel.get_children():
		if c is GeometryInstance3D:
			c.visible = false
	var meshes: Array = vm_glb.find_children("*", "MeshInstance3D", true, false)
	for mi in meshes:
		var m: MeshInstance3D = mi
		m.layers = 2
		if m.mesh != null:
			for si in m.mesh.get_surface_count():
				m.set_surface_override_material(si, m.get_active_material(si))
	_apply_vm_accent()
	vm_anim = Cfg.find_anim_player(vm_glb)
	if vm_anim != null:
		for nm in ["Idle", "Walk", "Run"]:
			if vm_anim.has_animation(nm):
				vm_anim.get_animation(nm).loop_mode = Animation.LOOP_LINEAR
		vm_anim.play("Idle")

func _apply_vm_accent() -> void:
	if vm_glb == null:
		return
	var acc: Color = Cfg.CHARACTERS[char_idx]["color"]
	var meshes: Array = vm_glb.find_children("*", "MeshInstance3D", true, false)
	for mi in meshes:
		var m: MeshInstance3D = mi
		if m.mesh == null:
			continue
		for si in m.mesh.get_surface_count():
			var mat: Material = m.get_active_material(si)
			if mat is StandardMaterial3D and (mat.resource_name == "fp_accent" or mat.resource_name == "fp_screen"):
				var dup: StandardMaterial3D = mat.duplicate()
				dup.albedo_color = acc
				dup.emission_enabled = true
				dup.emission = acc
				dup.emission_energy_multiplier = 0.5 if mat.resource_name == "fp_accent" else 1.2
				m.set_surface_override_material(si, dup)

func vm_action(nm: String) -> void:
	if vm_anim == null or not vm_anim.has_animation(nm):
		return
	vm_anim.play(nm, 0.06)
	vm_anim.queue(vm_state)

func _update_vm_anim(delta: float) -> void:
	if vm_anim == null:
		# v18.1: hand-held torch sway/bob (no GLB animation on the procedural viewmodel)
		if viewmodel != null:
			vm_t += delta
			var sp: float = clampf(_speed_now / 6.0, 0.0, 1.0)
			var k: float = 0.35 + sp
			viewmodel.position = VM_BASE_POS + Vector3(sin(vm_t * 7.0) * 0.006 * k, absf(sin(vm_t * 11.0)) * 0.010 * k - 0.004 * sp, 0.0)
			viewmodel.rotation_degrees = VM_BASE_ROT + Vector3(sin(vm_t * 5.0) * 1.2 * k, sin(vm_t * 3.0) * 1.6 * k, sin(vm_t * 4.0) * 1.0 * sp)
		return
	var want := "Idle"
	if _speed_now > 5.6:
		want = "Run"
	elif _speed_now > 0.25:
		want = "Walk"
	if want != vm_state:
		vm_state = want
		vm_anim.play(want, 0.15)
	if vm_state != "Idle":
		var nat: float = walk_nat if vm_state == "Walk" else run_nat
		vm_anim.speed_scale = clamp(_speed_now / max(nat, 0.5), 0.55, 1.75)
	else:
		vm_anim.speed_scale = 1.0

func _aim_assist_target():
	# second, forgiving check for floor pickups: nearest interactable inside a 24 deg cone
	var cam_pos: Vector3 = cam.global_position
	var fwd: Vector3 = -cam.global_transform.basis.z
	var best = null
	var best_score := 0.0
	for node in get_tree().get_nodes_in_group("interactable"):
		var it = node
		if it == null or not it.enabled or it.used:
			continue
		var tpos: Vector3 = (it as Node3D).global_position + Vector3(0.0, it.collider_y, 0.0)
		var to: Vector3 = tpos - cam_pos
		var d: float = to.length()
		if d > 2.9 or d < 0.15:
			continue
		var ang: float = fwd.angle_to(to.normalized())
		if ang > deg_to_rad(24.0):
			continue
		var score: float = 1.0 - ang / deg_to_rad(24.0) + 0.15 * (1.0 - d / 2.9)
		if score > best_score:
			best_score = score
			best = it
	return best

func _update_hero_sprite() -> void:
	if hero_spr == null:
		return
	var c := get_viewport().get_camera_3d()
	if c == null:
		return
	var local := c.global_position - global_position
	local.y = 0.0
	if local.length() < 0.05:
		return
	local = local.normalized()
	var fwd := -global_transform.basis.z
	fwd.y = 0.0
	fwd = fwd.normalized()
	var ang := fwd.signed_angle_to(local, Vector3.UP)
	var a: float = abs(ang)
	var key := "front"
	var flip := ang < 0.0
	if a > 2.2:
		key = "back"
		flip = false
	elif a > 1.05:
		key = "side"
	elif a > 0.5:
		key = "tq"
	if hero_tex.has(key) and hero_spr.texture != hero_tex[key]:
		hero_spr.texture = hero_tex[key]
	hero_spr.flip_h = flip

func toggle_third_person() -> void:
	third_person = not third_person
	cam.current = not third_person
	cam3.current = third_person
	if hero != null:
		hero.visible = third_person
	if viewmodel != null:
		viewmodel.visible = not third_person
	if vm_glb != null:
		vm_glb.visible = not third_person
	elif viewmodel != null:
		viewmodel.visible = not third_person

func set_character(idx: int) -> void:
	char_idx = idx
	cooldown = float(Cfg.CHARACTERS[idx]["cooldown"])
	cd_left = 0.0
	_apply_vm_accent()

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED and can_move and not downed and not dead:
		yaw -= event.relative.x * 0.0023 * Settings.mouse_sens
		pitch = clamp(pitch - event.relative.y * 0.0023 * Settings.mouse_sens, -1.45, 1.45)
		rotation.y = yaw
		head.rotation.x = pitch
	elif event.is_action_pressed("interact"):
		_do_interact()
	elif event.is_action_pressed("ability"):
		_do_ability()
	elif event.is_action_pressed("flashlight"):
		set_flashlight(not flashlight_on)
	elif event.is_action_pressed("third_person"):
		toggle_third_person()
	elif event.is_action_pressed("sword"):
		if game != null and game.sword_t > 0.0 and can_move and not downed and not dead:
			game.sword_strike()

func _do_interact() -> void:
	if dead:
		return
	if downed:
		if game.net_mode and not game.net_is_host:
			return      # co-op: teammates pull you up automatically
		game.try_revive()
		return
	if sit:
		_stand_up()
		return
	if not can_move:
		return
	if cur_target != null:
		play_hero_action("Interact")
		vm_action("Interact")
		game.use_interactable(cur_target.id)
	elif cur_seat != null:
		_sit_down(cur_seat)

func set_crouch(on: bool) -> void:
	crouching = on
	if capsule != null:
		var hh := 1.15 if crouching else 1.8
		(capsule.shape as CapsuleShape3D).height = hh
		capsule.position.y = hh * 0.5
	head.position.y = 1.02 if crouching else 1.62

func _sit_down(seat: Node3D) -> void:
	sit = true
	seat_node = seat
	crouching = false
	if capsule != null:
		(capsule.shape as CapsuleShape3D).height = 1.8
		capsule.position.y = 0.9
	global_position = seat.global_position
	yaw = seat.global_rotation.y
	rotation.y = yaw
	pitch = clamp(pitch, -0.55, 0.35)
	head.position.y = 1.08
	velocity = Vector3.ZERO
	vm_action("Interact")
	if game != null and game.hud != null:
		game.hud.message("Seated — [E] stand up", 1.6)

func _stand_up() -> void:
	if seat_node != null:
		var fwd: Vector3 = -seat_node.global_transform.basis.z
		global_position = seat_node.global_position + fwd * 0.85 + Vector3(0, 0.05, 0)
	seat_node = null
	sit = false
	head.position.y = 1.62
	velocity = Vector3.ZERO

func set_flashlight(on: bool) -> void:
	flashlight_on = on
	if flashlight != null:
		flashlight.visible = on
	if fl_lens != null:
		fl_lens.visible = on
	if game != null:
		game.sfx("beep")

func _do_ability() -> void:
	if cd_left > 0.0 or downed or dead or not can_move:
		return
	if game != null and game.in_safe:
		if game.hud != null:
			game.hud.message("Nothing works out here. Open the plant gate first.", 1.8)
		return
	var c: Dictionary = Cfg.CHARACTERS[char_idx]
	vm_action("Scan")
	play_hero_action("Interact")
	if game.net_mode and not game.net_is_host:
		# co-op client: the host applies the gameplay effect at our position
		Net.request_ability(char_idx, global_position, -global_transform.basis.z)
		cd_left = cooldown
		game.hud.message("ABILITY — " + str(c["ability"]), 2.5)
		return
	match c["id"]:
		"volt":
			game.decoy_clone()
		"cryo":
			game.spirit_blade()
		"echo":
			game.ghost_veil()
		"cocoa":
			game.alarm_clock()
	cd_left = cooldown
	game.hud.message("ABILITY — " + str(c["ability"]), 2.5)

func _physics_process(delta: float) -> void:
	if cd_left > 0.0:
		cd_left -= delta
	if invuln > 0.0:
		invuln -= delta
	if speed_boost_time > 0.0:
		speed_boost_time -= delta
	if radar_time > 0.0:
		radar_time -= delta

	if dead:
		return

	if downed:
		velocity = Vector3.ZERO
		down_timer -= delta
		if down_timer <= 0.0:
			game.player_died()
		return

	# v13: sitting — stay put, look around, press E to stand up
	if sit:
		velocity = Vector3.ZERO
		return

	# v13: crouch (hold C / CTRL / ALT) — lower capsule + eye, slower, quieter
	var want_crouch := Input.is_key_pressed(KEY_C) or Input.is_key_pressed(KEY_CTRL) or Input.is_key_pressed(KEY_ALT)
	if want_crouch != crouching:
		set_crouch(want_crouch)

	var ix := 0.0
	var iz := 0.0
	if can_move:
		if Input.is_action_pressed("move_forward"):
			iz -= 1.0
		if Input.is_action_pressed("move_back"):
			iz += 1.0
		if Input.is_action_pressed("move_left"):
			ix -= 1.0
		if Input.is_action_pressed("move_right"):
			ix += 1.0

	var moving := (ix != 0.0 or iz != 0.0) and can_move
	var want_sprint := moving and Input.is_action_pressed("sprint") and stamina > 1.0 and not crouching
	_sprinting = want_sprint
	if want_sprint:
		stamina = max(0.0, stamina - 20.0 * delta)
	else:
		stamina = min(100.0, stamina + 15.0 * delta)

	if moving:
		var sp := sprint_speed if want_sprint else base_speed
		if crouching:
			sp = base_speed * 0.5
		if speed_boost_time > 0.0:
			sp *= 1.45
		var v := Vector3(ix, 0.0, iz).normalized().rotated(Vector3.UP, yaw)
		velocity.x = v.x * sp
		velocity.z = v.z * sp
		noise_t -= delta
		if noise_t <= 0.0:
			noise_t = 0.35
			game.emit_noise(global_position, 1.2 if crouching else (13.0 if want_sprint else 4.5))
	else:
		velocity.x = move_toward(velocity.x, 0.0, 40.0 * delta)
		velocity.z = move_toward(velocity.z, 0.0, 40.0 * delta)

	velocity.y -= 20.0 * delta
	if is_on_floor():
		velocity.y = 0.0
	move_and_slide()

	# interaction ray
	cur_target = null
	cur_seat = null
	if can_move and not downed:
		var from := cam.global_position
		var dirv := -cam.global_transform.basis.z
		var q := PhysicsRayQueryParameters3D.create(from, from + dirv * 3.0)
		q.collision_mask = 2
		q.exclude = [get_rid()]
		var hit := get_world_3d().direct_space_state.intersect_ray(q)
		if hit:
			var col = hit["collider"]
			if col.is_in_group("interactable") and col.enabled and not col.used:
				cur_target = col
			elif col.is_in_group("seat"):
				cur_seat = col
		if cur_target == null:
			cur_target = _aim_assist_target()

func _process(delta: float) -> void:
	_update_hero(delta)
	_update_vm_anim(delta)
	if third_person and cam3 != null:
		cam3.rotation.x = clamp(-0.24 + pitch * 0.6, -1.2, 1.0)
	# v14: trauma-based screen shake + sprint FOV kick (awesome-gamedev-skills: game-feel, camera-systems)
	if game != null and cam != null:
		var sh: float = game.trauma * game.trauma * Settings.shake_scale
		var tt := Time.get_ticks_msec() * 0.001
		cam.h_offset = sin(tt * 37.0) * 0.07 * sh
		cam.v_offset = sin(tt * 43.0 + 1.3) * 0.055 * sh
		cam.rotation.z = sin(tt * 31.0) * 0.014 * sh
		var sprinting_now: bool = _sprinting and not sit and not crouching
		var target_fov: float = Settings.fov + (6.0 if sprinting_now else 0.0) + game.fov_punch * Settings.shake_scale
		cam.fov = lerpf(cam.fov, target_fov, clampf(6.0 * delta, 0.0, 1.0))
		_update_hero_sprite()
	if hero_spr != null and game != null:
		hero_spr.modulate = Color(1, 1, 1, 0.6) if game.player_invis_t > 0.0 else Color(1, 1, 1, 1)
	if downed or dead:
		head.position.y = 0.7
		return
	if velocity.length() > 0.5 and is_on_floor():
		bob_t += delta * 8.5
		head.position.y = 1.62 + sin(bob_t) * 0.03
	else:
		head.position.y = lerp(head.position.y, 1.62, 8.0 * delta)

func _upgrade_hero_look(root: Node3D) -> void:
	# v17: richer shading on the rigged hero (rim light, damp specular, tuned roughness)
	for c in root.find_children("*", "MeshInstance3D", true, false):
		var m3 := c as MeshInstance3D
		if m3.mesh == null:
			continue
		for si in m3.mesh.get_surface_count():
			var m = m3.mesh.surface_get_material(si)
			if m is StandardMaterial3D:
				var sm := m as StandardMaterial3D
				sm.rim_enabled = true
				sm.rim = 0.55
				sm.rim_tint = 0.35
				sm.metallic_specular = 0.42
				sm.roughness = clampf(sm.roughness + 0.08, 0.25, 0.95)

func _apply_anime_look(root: Node3D) -> void:
	# v25: player character gets the anime treatment - two-tone cel bands, warm rim and an ink outline - while
	# the factory keeps its realistic PBR look (stylised hero against a realistic world)
	for c in root.find_children("*", "MeshInstance3D", true, false):
		var m3 := c as MeshInstance3D
		if m3.mesh == null:
			continue
		for si in m3.mesh.get_surface_count():
			var src = m3.get_active_material(si)
			var col := Color(0.92, 0.85, 0.78)
			if src is BaseMaterial3D:
				col = (src as BaseMaterial3D).albedo_color
			var sm := ShaderMaterial.new()
			sm.shader = ANIME_CHAR_SHADER
			sm.set_shader_parameter("albedo", col)
			var om := ShaderMaterial.new()
			om.shader = ANIME_OUTLINE_SHADER
			om.set_shader_parameter("outline_width", 0.018)
			sm.next_pass = om
			m3.set_surface_override_material(si, sm)
