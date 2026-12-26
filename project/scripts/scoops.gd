extends CharacterBody3D
## Mr. Scoops: ice-cream creature — detailed procedural model, AI states, antics.

var world = null
var game = null

var state := "PATROL"
var path: Array = []
var path_i := 0
var repath_t := 0.0
var state_t := 0.0
var stun_t := 0.0
var attack_cd := 0.0
var patrol_wait := 0.0
var last_seen := Vector3.ZERO
var lost_t := 0.0
var suspicious_pos := Vector3.ZERO
var sight_range := 14.0
var rng := RandomNumberGenerator.new()
var antic_t := 0.0
var antic_name := ""
var vision_t := 0.0
var home_cell := Vector2i(17, 12)

# --- hunter mode + decoy targeting (v8) ---
var decoy = null
var hunt_decoy := false
var hunter_t := 0.0
var hunter_next := 600.0
var ignore_cd := 0.0
const HUNTER_SPEED := 6.4
const HUNTER_DURATION := 16.0
const REACH := 1.7

var model: Node3D
var rig: Node3D
var head_node: Node3D
var arm_l: Node3D
var arm_r: Node3D
var eye_glow: MeshInstance3D
var spr: Sprite3D
var spr_tex := {}
var glb_model: Node3D = null
var glb_base_y := 0.0
var _anim_t := 0.0
var _stuck_check_t := 0.0
# --- v17: skeleton pose + post-kill FEAST state ---
var skel: Skeleton3D = null
var rig_bones := {}
var rig_t := 0.0
var feast_t := 0.0
const FEAST_DURATION := 22.0
const RIG_BONE_NAMES := ["hips", "spine", "chest", "head", "arm_L_upper", "arm_R_upper", "arm_L_lower", "arm_R_lower", "leg_L_upper", "leg_R_upper", "leg_L_lower", "leg_R_lower"]
var _last_pos := Vector3.ZERO

# scale calibration: reference sheet says Mr. Scoops ~2.4m (top of scoop crown ≈ 2.65m)
const RIG_BASE := 0.64

func _ready() -> void:
	collision_layer = 4
	collision_mask = 1
	var shape := CapsuleShape3D.new()
	shape.radius = 0.62
	shape.height = 2.95
	var cs := CollisionShape3D.new()
	cs.shape = shape
	cs.position = Vector3(0, 1.47, 0)
	add_child(cs)
	rng.seed = 424242
	_build_model()
	# prefer the Blender-authored GLB model; fall back to the concept-art billboard
	model.visible = false
	if not _try_build_glb():
		_build_sprite()

func _try_build_glb() -> bool:
	var node := Cfg.spawn_model("res://assets/models/scoops.glb", self, 2.95, true)
	if node == null:
		return false
	glb_model = node
	glb_base_y = node.position.y
	_init_rig(node)
	return true

func _build_sprite() -> void:
	for k in ["front", "tq", "side", "back"]:
		spr_tex[k] = load("res://assets/sprites/scoops_%s.png" % k)
	spr = Sprite3D.new()
	spr.texture = spr_tex["front"]
	spr.billboard = BaseMaterial3D.BILLBOARD_FIXED_Y
	spr.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
	spr.shaded = false
	spr.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR
	spr.pixel_size = 2.75 / 512.0
	spr.position.y = 1.375
	add_child(spr)

func _update_sprite_view() -> void:
	if spr == null:
		return
	var cam := get_viewport().get_camera_3d()
	if cam == null:
		return
	var local := cam.global_position - global_position
	local.y = 0.0
	if local.length() < 0.05:
		return
	local = local.normalized()
	# scoops' visual front is its +Z (the rig was built facing +Z)
	var fwd := global_transform.basis.z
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
	if spr_tex.has(key) and spr.texture != spr_tex[key]:
		spr.texture = spr_tex[key]
	spr.flip_h = flip

func _scoop(parent: Node3D, r: float, pos: Vector3, col: Color, sc: Vector3 = Vector3.ONE, emis: float = 0.0) -> MeshInstance3D:
	var m := Cfg.sphere(parent, r, pos, col, emis)
	m.scale = sc
	return m

func _spike(parent: Node3D, pos: Vector3, rot_deg: Vector3, h: float = 0.5, r: float = 0.15) -> void:
	var sp := Cfg.cyl(parent, 0.0, r, h, pos, Cfg.C_WAFER)
	sp.rotation_degrees = rot_deg

func _syrup_cap(parent: Node3D, pos: Vector3, r: float) -> void:
	var s := Cfg.sphere(parent, r, pos, Cfg.C_SYRUP)
	s.scale = Vector3(1.0, 0.45, 1.0)
	Cfg.sphere(parent, r * 0.24, pos + Vector3(r * 0.55, -r * 0.55, 0.1), Cfg.C_SYRUP)
	Cfg.sphere(parent, r * 0.20, pos + Vector3(-r * 0.35, -r * 0.8, 0.15), Cfg.C_SYRUP)

func _build_model() -> void:
	model = Node3D.new()
	add_child(model)
	rig = Node3D.new()
	model.add_child(rig)
	rig.scale = Vector3(RIG_BASE, RIG_BASE, RIG_BASE)

	# ---- legs: waffle cone shins with fused scoops ----
	for sx in [-1.0, 1.0]:
		var thigh_col = Cfg.C_LAVENDER if sx < 0 else Cfg.C_MINT
		_scoop(rig, 0.42, Vector3(0.42 * sx, 0.82, 0), thigh_col, Vector3(1.0, 1.0, 0.95))
		Cfg.cyl(rig, 0.30, 0.20, 0.62, Vector3(0.42 * sx, 0.34, 0), Cfg.C_WAFER)
		Cfg.sphere(rig, 0.24, Vector3(0.42 * sx, 0.08, 0.08), Cfg.C_SYRUP)
		_spike(rig, Vector3(0.42 * sx, 0.45, 0.30), Vector3(60, 0, 0), 0.34, 0.1)

	# ---- pelvis + torso (brute chest) ----
	_scoop(rig, 0.55, Vector3(0, 1.15, 0), Cfg.C_CHOCOLATE, Vector3(1.05, 0.9, 0.85))
	_scoop(rig, 0.80, Vector3(0, 1.78, 0), Cfg.C_VANILLA, Vector3(1.0, 1.0, 0.82))

	# torso scoops embedded (pastel)
	_scoop(rig, 0.34, Vector3(0.48, 1.95, 0.45), Cfg.C_MINT, Vector3(1, 1, 0.8))
	_scoop(rig, 0.30, Vector3(-0.5, 1.85, 0.5), Cfg.C_SKY, Vector3(1, 1, 0.8))
	_scoop(rig, 0.26, Vector3(0.05, 2.1, 0.55), Cfg.C_BUTTER)
	_scoop(rig, 0.24, Vector3(-0.25, 1.5, 0.6), Cfg.C_LAVENDER)
	_scoop(rig, 0.22, Vector3(0.3, 1.45, 0.6), Cfg.C_PINK)
	# back scoops
	_scoop(rig, 0.34, Vector3(-0.3, 1.9, -0.55), Cfg.C_LAVENDER)
	_scoop(rig, 0.30, Vector3(0.35, 1.7, -0.5), Cfg.C_MINT)

	# shoulders (scoop balls) + syrup cap on the right
	_scoop(rig, 0.44, Vector3(-0.98, 2.05, 0), Cfg.C_PINK, Vector3(1.05, 0.95, 1.0))
	_scoop(rig, 0.44, Vector3(0.98, 2.05, 0), Cfg.C_SKY, Vector3(1.05, 0.95, 1.0))
	_syrup_cap(rig, Vector3(0.98, 2.42, 0), 0.30)

	# waffle-cone spikes on shoulders (reference sheet)
	_spike(rig, Vector3(1.22, 2.42, 0.0), Vector3(0, 0, -28), 0.52, 0.16)
	_spike(rig, Vector3(1.06, 2.42, -0.22), Vector3(-18, 0, -8), 0.42, 0.13)
	_spike(rig, Vector3(-1.22, 2.42, 0.0), Vector3(0, 0, 28), 0.52, 0.16)
	_spike(rig, Vector3(-1.06, 2.42, -0.22), Vector3(-18, 0, 8), 0.42, 0.13)

	# sprinkles on the chest
	var spk := [[0.12, 2.0, 0.63, 0.5], [-0.3, 1.75, 0.66, -0.8], [0.3, 1.62, 0.68, 0.2], [-0.05, 1.45, 0.63, 1.1], [0.42, 2.12, 0.52, -0.4]]
	for i in spk.size():
		var sbox := Cfg.box(rig, Vector3(0.14, 0.045, 0.05), Vector3(spk[i][0], spk[i][1], spk[i][2]),
			[Cfg.C_PINK, Cfg.C_MINT, Cfg.C_SKY, Cfg.C_BUTTER, Cfg.C_CHERRY][i % 5])
		sbox.rotation_degrees = Vector3(0, 20 * i, 25.0 * spk[i][3])

	# ---- arms: pivot at shoulder (chocolate right / strawberry left) ----
	arm_r = Node3D.new()
	arm_r.position = Vector3(0.98, 2.0, 0)
	rig.add_child(arm_r)
	Cfg.cyl(arm_r, 0.26, 0.22, 0.66, Vector3(0, -0.38, 0), Cfg.C_CHOCOLATE)
	_scoop(arm_r, 0.30, Vector3(0, -0.72, 0), Cfg.C_MINT)
	Cfg.cyl(arm_r, 0.24, 0.19, 0.55, Vector3(0, -1.05, 0), Cfg.C_WAFER)
	Cfg.sphere(arm_r, 0.34, Vector3(0, -1.42, 0.02), Cfg.C_CHOCOLATE)
	Cfg.sphere(arm_r, 0.10, Vector3(0.2, -1.32, 0.16), Cfg.C_SYRUP)
	_spike(arm_r, Vector3(0.18, -0.92, 0), Vector3(0, 0, -70), 0.42, 0.12)
	_spike(arm_r, Vector3(0.0, -1.1, -0.18), Vector3(-70, 0, 0), 0.36, 0.11)

	arm_l = Node3D.new()
	arm_l.position = Vector3(-0.98, 2.0, 0)
	rig.add_child(arm_l)
	Cfg.cyl(arm_l, 0.26, 0.22, 0.66, Vector3(0, -0.38, 0), Cfg.C_STRAWBERRY)
	_scoop(arm_l, 0.30, Vector3(0, -0.72, 0), Cfg.C_LAVENDER)
	Cfg.cyl(arm_l, 0.24, 0.19, 0.55, Vector3(0, -1.05, 0), Cfg.C_WAFER)
	Cfg.sphere(arm_l, 0.34, Vector3(0, -1.42, 0.02), Cfg.C_STRAWBERRY)
	_spike(arm_l, Vector3(-0.18, -0.92, 0), Vector3(0, 0, 70), 0.42, 0.12)
	_spike(arm_l, Vector3(0.0, -1.1, -0.18), Vector3(-70, 0, 0), 0.36, 0.11)

	# ---- head ----
	head_node = Node3D.new()
	head_node.position = Vector3(0, 2.62, 0)
	rig.add_child(head_node)
	_scoop(head_node, 0.56, Vector3.ZERO, Cfg.C_VANILLA, Vector3(1.1, 0.95, 1.0))

	# angry brows (lavender)
	var bl := Cfg.box(head_node, Vector3(0.30, 0.09, 0.1), Vector3(-0.24, 0.23, 0.47), Cfg.C_LAVENDER)
	bl.rotation_degrees = Vector3(0, 0, 18)
	var br2 := Cfg.box(head_node, Vector3(0.30, 0.09, 0.1), Vector3(0.24, 0.23, 0.47), Cfg.C_LAVENDER)
	br2.rotation_degrees = Vector3(0, 0, -18)

	# glowing eyes: white sclera + colored iris (chocolate / candy pink)
	Cfg.sphere(head_node, 0.135, Vector3(0.22, 0.03, 0.44), Color(1, 0.98, 0.9), 1.5)
	Cfg.sphere(head_node, 0.07, Vector3(0.23, 0.03, 0.55), Cfg.C_CHOCOLATE)
	Cfg.sphere(head_node, 0.135, Vector3(-0.20, 0.04, 0.44), Color(1, 0.98, 0.9), 1.5)
	eye_glow = Cfg.sphere(head_node, 0.065, Vector3(-0.21, 0.04, 0.55), Cfg.C_PINK, 0.6)

	# huge fanged maw
	var mouth := Cfg.sphere(head_node, 0.30, Vector3(0, -0.18, 0.43), Color(0.22, 0.04, 0.07))
	mouth.scale = Vector3(1.5, 0.8, 0.5)
	var tongue := Cfg.sphere(head_node, 0.13, Vector3(0, -0.26, 0.52), Color(0.85, 0.2, 0.25))
	tongue.scale = Vector3(1.3, 0.45, 1.0)
	# upper fangs (tip down)
	for tx in [-0.26, -0.15, -0.03, 0.09, 0.21]:
		Cfg.cyl(head_node, 0.05, 0.0, 0.15, Vector3(tx, -0.07, 0.60), Color(0.98, 0.95, 0.85))
	# lower fangs (tip up)
	for tx in [-0.2, -0.07, 0.07, 0.2]:
		Cfg.cyl(head_node, 0.0, 0.045, 0.13, Vector3(tx, -0.30, 0.60), Color(0.98, 0.95, 0.85))
	# chin drips
	Cfg.sphere(head_node, 0.05, Vector3(0.05, -0.42, 0.42), Cfg.C_CREAM)
	Cfg.sphere(head_node, 0.04, Vector3(-0.1, -0.47, 0.4), Cfg.C_CREAM)

	# ---- scoop crown (pastel chaos) ----
	_scoop(head_node, 0.42, Vector3(-0.18, 0.60, -0.05), Cfg.C_MINT)
	_scoop(head_node, 0.40, Vector3(0.36, 0.55, 0.05), Cfg.C_LAVENDER)
	_scoop(head_node, 0.38, Vector3(-0.55, 0.35, 0.1), Cfg.C_PINK)
	_scoop(head_node, 0.33, Vector3(0.05, 0.95, -0.15), Cfg.C_SKY)
	_scoop(head_node, 0.32, Vector3(-0.35, 0.95, -0.2), Cfg.C_BUTTER)
	_scoop(head_node, 0.33, Vector3(0.42, 0.9, -0.22), Cfg.C_CHOCOLATE)
	_scoop(head_node, 0.27, Vector3(0.02, 1.25, -0.1), Cfg.C_VANILLA)
	_scoop(head_node, 0.30, Vector3(0.6, 0.55, -0.3), Cfg.C_STRAWBERRY)
	_syrup_cap(head_node, Vector3(-0.18, 0.96, -0.05), 0.30)
	_syrup_cap(head_node, Vector3(0.42, 1.18, -0.22), 0.22)

	# wafer sticks sticking out of the crown
	var sticks := [[-0.35, 1.2, 0.02, 25.0, 12.0], [0.5, 1.1, -0.05, -30.0, -8.0], [0.1, 1.45, 0.05, 8.0, 20.0], [-0.62, 0.95, -0.1, 40.0, 0.0]]
	for st in sticks:
		var wst := Cfg.cyl(head_node, 0.035, 0.035, 0.6, Vector3(st[0], st[1], st[2]), Cfg.C_WAFER)
		wst.rotation_degrees = Vector3(st[3], st[4], st[3] * 0.5)

	# waffle shard
	var shard := Cfg.box(head_node, Vector3(0.04, 0.34, 0.5), Vector3(-0.82, 0.7, 0.05), Cfg.C_WAFER)
	shard.rotation_degrees = Vector3(0, 12, 35)

	# cherries + stems
	for cp in [[0.17, 1.42, -0.05], [-0.08, 1.36, 0.2], [0.3, 1.3, 0.12]]:
		Cfg.sphere(head_node, 0.09, Vector3(cp[0], cp[1], cp[2]), Cfg.C_CHERRY)
		var stem := Cfg.cyl(head_node, 0.013, 0.013, 0.14, Vector3(cp[0] + 0.03, cp[1] + 0.12, cp[2]), Color(0.25, 0.18, 0.1))
		stem.rotation_degrees = Vector3(0, 0, -18)

	# red bow tie at the neck
	Cfg.box(head_node, Vector3(0.32, 0.22, 0.06), Vector3(-0.2, -0.54, 0.52), Color(0.95, 0.15, 0.18), false, 0.35)
	Cfg.box(head_node, Vector3(0.32, 0.22, 0.06), Vector3(0.2, -0.54, 0.52), Color(0.95, 0.15, 0.18), false, 0.35)
	Cfg.box(head_node, Vector3(0.1, 0.12, 0.09), Vector3(0, -0.54, 0.54), Color(0.95, 0.15, 0.18), false, 0.35)

func _process(delta: float) -> void:
	_pose_rig(delta)
	if model == null or rig == null or game == null:
		return
	_update_sprite_view()
	if game.phase == "ENDING" or game.phase == "CREDITS" or game.phase == "QC":
		return
	_anim_t += delta
	if antic_t > 0.0:
		return
	var base := RIG_BASE
	var moving := velocity.length() > 0.4
	var breathe := 1.0 + sin(_anim_t * 2.0) * 0.012
	rig.scale = Vector3(base, base * breathe, base)
	model.position.y = abs(sin(_anim_t * 7.5)) * 0.05 if moving else 0.0
	var sway := sin(_anim_t * 7.5) * 0.25 if moving else sin(_anim_t * 1.6) * 0.05
	arm_r.rotation.x = sway
	arm_l.rotation.x = -sway
	head_node.rotation.z = sin(_anim_t * 1.3) * 0.03
	if glb_model != null:
		glb_model.position.y = glb_base_y + (abs(sin(_anim_t * 7.5)) * 0.06 if moving else 0.0)
		glb_model.rotation.z = sin(_anim_t * (7.5 if moving else 1.2)) * (0.05 if moving else 0.02)

func _face(dir: Vector3) -> void:
	if dir.length_squared() < 0.0001:
		return
	rotation.y = lerp_angle(rotation.y, atan2(dir.x, dir.z), 0.16)

func _set_state(s: String) -> void:
	if state == s:
		return
	state = s
	state_t = 0.0
	repath_t = 0.0
	if s == "HUNT":
		_cancel_antic()

func _cancel_antic() -> void:
	antic_t = 0.0
	antic_name = ""
	if model:
		var t := create_tween()
		t.tween_property(model, "rotation", Vector3.ZERO, 0.15)
		t.parallel().tween_property(arm_r, "rotation", Vector3.ZERO, 0.15)
		t.parallel().tween_property(arm_l, "rotation", Vector3.ZERO, 0.15)

func lure() -> void:
	_set_state("LURED")
	repath_t = 0.0

# ---------------- AI ----------------

func can_see_point(pos: Vector3, excludes: Array = []) -> bool:
	var to: Vector3 = pos - global_position
	var sr := sight_range
	if game.player != null and not game.player.flashlight_on:
		sr *= 0.55           # v17: a switched-off torch makes you much harder to spot
	if to.length() > sr:
		return false
	var flat := Vector3(to.x, 0, to.z)
	if flat.length() > 3.0:
		var fwd := Vector3(sin(rotation.y), 0, cos(rotation.y))
		if fwd.dot(flat.normalized()) < 0.15:
			return false
	var from := global_position + Vector3(0, 1.6, 0)
	var targetp: Vector3 = pos + Vector3(0, 1.4, 0)
	var q := PhysicsRayQueryParameters3D.create(from, targetp)
	q.collision_mask = 1
	var ex: Array = [get_rid()]
	for e in excludes:
		ex.append(e)
	q.exclude = ex
	var hit := get_world_3d().direct_space_state.intersect_ray(q)
	return hit.is_empty()

func can_see_player() -> bool:
	var p = game.player
	if p == null or p.downed or p.dead:
		return false
	if game.in_safe or world.zone_name_at_pos(p.global_position) == "SAFE ROOM":
		return false
	if state == "FEAST":
		return false
	if game.phase == "ENDING" or game.phase == "CREDITS" or game.phase == "QC":
		return false
	if game.player_invis_t > 0.0:
		return false
	return can_see_point(p.global_position, [p.get_rid()])

func can_see_decoy() -> bool:
	if decoy == null or not is_instance_valid(decoy):
		return false
	if game.phase == "ENDING" or game.phase == "CREDITS" or game.phase == "QC":
		return false
	return can_see_point(decoy.global_position)

func _notice() -> void:
	# vision check used by the non-hunting states: player first, then the decoy
	if state == "FEAST":
		return
	if can_see_player():
		hunt_decoy = false
		if ignore_cd <= 0.0:
			var p_ign := ignore_chance()
			if p_ign > 0.0 and rng.randf() < p_ign and global_position.distance_to(game.player.global_position) > 3.4:
				ignore_cd = 2.2
				return              # v19: he glances at you and keeps walking - not worth it yet
		_start_hunt()
	elif can_see_decoy():
		hunt_decoy = true
		last_seen = decoy.global_position
		if state != "HUNT":
			_set_state("HUNT")
			lost_t = 0.0
			game.on_scoops_saw_player()

func hunter_interval() -> float:
	# v19: progress-driven - 10 minutes with zero progress, ~45 s at the end of the shift
	var d: float = clampf(game.danger() / 0.95, 0.0, 1.0)
	return lerpf(600.0, 45.0, pow(d, 0.8))

func ignore_chance() -> float:
	# v19: early on he often ignores you walking past; that mercy disappears with progress
	return lerpf(0.78, 0.0, clampf(game.danger() / 0.9, 0.0, 1.0))

func _enter_hunter() -> void:
	hunter_t = HUNTER_DURATION
	hunt_decoy = false
	last_seen = game.player.global_position
	lost_t = 0.0
	_set_state("HUNT")
	game.hud.message("HUNTER MODE — he is sprinting across the map for you!", 3.0)
	game.sfx("alarm")

func hunter_off(min_next: float = 24.0) -> void:
	hunter_t = 0.0
	if hunter_next < min_next:
		hunter_next = min_next

func on_progress() -> void:
	# each map breakthrough shortens the wait to the next hunter wave (progress-driven interval)
	hunter_next = min(hunter_next, hunter_interval())

func _hunt_target() -> Dictionary:
	var p = game.player
	var ppos: Vector3 = p.global_position
	var p_hidden: bool = game.player_invis_t > 0.0
	if decoy != null and is_instance_valid(decoy):
		var dpos: Vector3 = decoy.global_position
		var dd := global_position.distance_to(dpos)
		var dp := global_position.distance_to(ppos)
		if p_hidden or hunt_decoy or dd <= dp * 0.9:
			return {"pos": dpos, "decoy": true}
	return {"pos": ppos, "decoy": false}

func _attack_decoy() -> void:
	decoy = null
	hunt_decoy = false
	stun_t = 1.4
	patrol_wait = 1.0
	game.on_decoy_eaten()
	_set_state("SEARCH")
	lost_t = 0.0

func hear_noise(pos: Vector3, radius: float) -> void:
	if state == "FEAST":
		return
	if game.in_safe or world.zone_name_at_pos(pos) == "SAFE ROOM":
		return
	if state == "HUNT" or state == "LURED":
		return
	if stun_t > 0.0:
		return
	if global_position.distance_to(pos) <= radius:
		suspicious_pos = pos
		_set_state("SUSPICIOUS")

func _start_hunt() -> void:
	if state != "HUNT":
		_set_state("HUNT")
		lost_t = 0.0
		last_seen = game.player.global_position
		game.on_scoops_saw_player()

func _attack() -> void:
	attack_cd = 6.0
	stun_t = 0.0
	antic_t = 0.0
	patrol_wait = 1.5
	game.knockdown_player()
	game.on_scoops_feast()
	feast_t = FEAST_DURATION
	_set_state("FEAST")

func _tick_feast(delta: float) -> void:
	velocity.x = 0.0
	velocity.z = 0.0
	velocity.y -= 20.0 * delta
	if is_on_floor():
		velocity.y = 0.0
	move_and_slide()
	feast_t -= delta
	if feast_t <= 0.0:
		feast_t = 0.0
		_set_state("PATROL")
		game.hud.message("Mr. Scoops lifts his head... he is looking again.", 2.5)

func _follow_path(delta: float, speed: float) -> bool:
	# stuck recovery: if a prop blocks the grid path, skip to the next waypoint
	_stuck_check_t -= delta
	if _stuck_check_t <= 0.0:
		_stuck_check_t = 0.6
		if path_i < path.size() and global_position.distance_to(_last_pos) < 0.15:
			path_i += 1
		_last_pos = global_position
	if path_i >= path.size():
		velocity.x = 0.0
		velocity.z = 0.0
		velocity.y -= 20.0 * delta
		if is_on_floor():
			velocity.y = 0.0
		move_and_slide()
		return true
	var target: Vector3 = world.center_of_cell(path[path_i])
	var to: Vector3 = target - global_position
	to.y = 0.0
	if to.length() < 0.28:
		path_i += 1
		return false
	var dir := to.normalized()
	velocity.x = dir.x * speed
	velocity.z = dir.z * speed
	_face(dir)
	velocity.y -= 20.0 * delta
	if is_on_floor():
		velocity.y = 0.0
	move_and_slide()
	return false

func _physics_process(delta: float) -> void:
	if game == null:
		return
	sight_range = 14.0 + 4.0 * game.danger()
	if stun_t > 0.0:
		stun_t -= delta
		velocity.x = 0.0
		velocity.z = 0.0
		velocity.y -= 20.0 * delta
		if is_on_floor():
			velocity.y = 0.0
		move_and_slide()
		if stun_t <= 0.0:
			_set_state("PATROL")
		return
	if attack_cd > 0.0:
		attack_cd -= delta
	if ignore_cd > 0.0:
		ignore_cd -= delta
	if game.phase == "ENDING" or game.phase == "CREDITS" or game.phase == "QC":
		return
	state_t += delta
	# --- HUNTER MODE: periodic wave, faster cycles as the player progresses ---
	if hunter_t > 0.0:
		hunter_t -= delta
		if hunter_t <= 0.0:
			hunter_next = hunter_interval()
			if state == "HUNT":
				_set_state("SEARCH")
			game.hud.message("Hunter mode is over — breathe.", 2.0)
	elif state != "LURED" and state != "FEAST":
		hunter_next -= delta
		if hunter_next <= 0.0:
			_enter_hunter()
	# invisible: he cannot see you, but a direct touch still hits
	if game.player_invis_t > 0.0 and attack_cd <= 0.0 and stun_t <= 0.0 and antic_t <= 0.0:
		var pv = game.player
		if pv != null and not pv.downed and not pv.dead and pv.invuln <= 0.0:
			if global_position.distance_to(pv.global_position) <= REACH + 0.1:
				_attack()
				return
	if antic_t > 0.0:
		antic_t -= delta
		velocity.x = 0.0
		velocity.z = 0.0
		velocity.y -= 20.0 * delta
		if is_on_floor():
			velocity.y = 0.0
		move_and_slide()
		return
	match state:
		"PATROL": _tick_patrol(delta)
		"SUSPICIOUS": _tick_suspicious(delta)
		"HUNT": _tick_hunt(delta)
		"SEARCH": _tick_search(delta)
		"FEAST": _tick_feast(delta)
		"LURED": _tick_lured(delta)

func _tick_patrol(delta: float) -> void:
	if patrol_wait > 0.0:
		patrol_wait -= delta
		velocity.x = 0.0
		velocity.z = 0.0
		velocity.y -= 20.0 * delta
		if is_on_floor():
			velocity.y = 0.0
		move_and_slide()
		vision_t -= delta
		if vision_t <= 0.0:
			vision_t = 0.15
			_notice()
		return
	if path_i >= path.size():
		var c: Vector2i = world.random_floor_cell(rng)
		path = world.bfs(world.cell_of(global_position), c)
		path_i = 0
		patrol_wait = rng.randf_range(1.2, 2.6) if path.size() > 0 else 0.0
		if rng.randf() < 0.55:
			_start_random_antic()
		return
	_follow_path(delta, 1.6)
	vision_t -= delta
	if vision_t <= 0.0:
		vision_t = 0.15
		_notice()

func _tick_suspicious(delta: float) -> void:
	repath_t -= delta
	if repath_t <= 0.0:
		repath_t = 1.2
		path = world.bfs(world.cell_of(global_position), world.cell_of(suspicious_pos))
		path_i = 0
	var done := _follow_path(delta, 2.2)
	if done or state_t > 14.0:
		patrol_wait = 2.2
		_set_state("PATROL")
		return
	vision_t -= delta
	if vision_t <= 0.0:
		vision_t = 0.15
		_notice()

func _tick_hunt(delta: float) -> void:
	var p = game.player
	if p == null or p.downed or p.dead:
		_set_state("PATROL")
		return
	var tgt := _hunt_target()
	var tp: Vector3 = tgt["pos"]
	var is_decoy: bool = tgt["decoy"]
	vision_t -= delta
	if vision_t <= 0.0:
		vision_t = 0.12
		if is_decoy:
			last_seen = tp
			lost_t = 0.0
		elif hunter_t > 0.0 and game.player_invis_t <= 0.0:
			# hunter mode: he always knows where you are
			last_seen = tp
			lost_t = 0.0
		elif can_see_player():
			last_seen = p.global_position
			lost_t = 0.0
		else:
			lost_t += 0.12
	if lost_t > 4.0:
		_set_state("SEARCH")
		return
	repath_t -= delta
	if repath_t <= 0.0:
		repath_t = 0.2 if hunter_t > 0.0 else 0.35
		path = world.bfs(world.cell_of(global_position), world.cell_of(last_seen))
		path_i = 0
	var dist := global_position.distance_to(tp)
	if dist <= REACH and attack_cd <= 0.0:
		if is_decoy:
			_attack_decoy()
			return
		if p.invuln <= 0.0:
			_attack()
			return
	var spd: float = 4.2 + 0.6 * float(game.danger())
	if hunter_t > 0.0:
		spd = HUNTER_SPEED
	_follow_path(delta, spd)

func _tick_search(delta: float) -> void:
	repath_t -= delta
	if repath_t <= 0.0:
		repath_t = 1.0
		path = world.bfs(world.cell_of(global_position), world.cell_of(last_seen))
		path_i = 0
	var done := _follow_path(delta, 2.6)
	if done:
		velocity.x = 0.0
		velocity.z = 0.0
		if state_t > 3.0:
			_set_state("PATROL")
	vision_t -= delta
	if vision_t <= 0.0:
		vision_t = 0.15
		_notice()

func _tick_lured(delta: float) -> void:
	var bellpos: Vector3 = game.bell_world_pos
	repath_t -= delta
	if repath_t <= 0.0:
		repath_t = 0.7
		path = world.bfs(world.cell_of(global_position), world.cell_of(bellpos))
		path_i = 0
	var flat := bellpos - global_position
	flat.y = 0.0
	if flat.length() < 1.2:
		velocity.x = 0.0
		velocity.z = 0.0
		velocity.y -= 20.0 * delta
		if is_on_floor():
			velocity.y = 0.0
		move_and_slide()
		rotation.y += delta * 0.8
	else:
		_follow_path(delta, 2.6)
	vision_t -= delta
	if vision_t <= 0.0:
		vision_t = 0.15
		_notice()

# ---------------- antics ----------------

func _start_random_antic() -> void:
	if antic_t > 0.0 or state != "PATROL":
		return
	var names := ["lick", "dance", "slip", "taunt"]
	play_antic(names[rng.randi_range(0, 3)])

func play_antic(kind: String) -> void:
	if antic_t > 0.0:
		return
	antic_name = kind
	match kind:
		"lick":
			antic_t = 2.0
			_antic_lick()
		"dance":
			antic_t = 2.4
			_antic_dance()
		"slip":
			antic_t = 2.0
			_antic_slip()
		"taunt":
			antic_t = 1.9
			_antic_taunt()

func _antic_lick() -> void:
	var t := create_tween()
	t.tween_property(arm_r, "rotation:x", -2.15, 0.45)
	await get_tree().create_timer(1.25).timeout
	var t2 := create_tween()
	t2.tween_property(arm_r, "rotation:x", 0.0, 0.35)
	await get_tree().create_timer(0.4).timeout
	if antic_name == "lick":
		antic_t = 0.0
		antic_name = ""

func _antic_dance() -> void:
	var seq := [0.5, -0.5, 0.5, -0.5, 0.25, 0.0]
	for a in seq:
		if state != "PATROL":
			break
		var t := create_tween()
		t.tween_property(model, "rotation:y", a, 0.28)
		await get_tree().create_timer(0.3).timeout
	var t2 := create_tween()
	t2.tween_property(model, "rotation:y", 0.0, 0.1)
	antic_t = 0.0
	antic_name = ""

func _antic_slip() -> void:
	var t := create_tween()
	t.tween_property(model, "rotation:x", deg_to_rad(-82.0), 0.35).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_IN)
	await get_tree().create_timer(1.25).timeout
	var t2 := create_tween()
	t2.tween_property(model, "rotation:x", 0.0, 0.35)
	await get_tree().create_timer(0.4).timeout
	if antic_name == "slip":
		antic_t = 0.0
		antic_name = ""

func _antic_taunt() -> void:
	var t := create_tween()
	t.tween_property(arm_r, "rotation:x", -1.35, 0.4)
	var t2 := create_tween()
	t2.tween_property(arm_r, "rotation:y", 0.35, 0.25)
	t2.tween_property(arm_r, "rotation:y", -0.35, 0.25)
	t2.tween_property(arm_r, "rotation:y", 0.0, 0.25)
	await get_tree().create_timer(1.5).timeout
	var t3 := create_tween()
	t3.tween_property(arm_r, "rotation", Vector3.ZERO, 0.3)
	antic_t = 0.0
	antic_name = ""

func teleport_to(p: Vector3) -> void:
	global_position = p
	path.clear()
	path_i = 0

# ---------------------------------------------------------------- v17 rig + pose
func _init_rig(node: Node3D) -> void:
	skel = node.find_child("Skeleton3D", true, false) as Skeleton3D
	if skel == null:
		return
	for nm in RIG_BONE_NAMES:
		var idx := skel.find_bone(str(nm))
		if idx >= 0:
			rig_bones[str(nm)] = idx

func _rot_bone(nm: String, e: Vector3) -> void:
	if skel == null or not rig_bones.has(nm):
		return
	skel.set_bone_pose_rotation(int(rig_bones[nm]), Quaternion.from_euler(e))

func _pose_rig(delta: float) -> void:
	if skel == null:
		return
	var hunting: bool = state == "HUNT" or hunter_t > 0.0 and state == "HUNT"
	var v2 := 0.0 if (state == "FEAST" or stun_t > 0.0) else Vector2(velocity.x, velocity.z).length()
	rig_t += delta * (1.0 + v2 * 0.35)
	var amp := 0.0
	var freq := 4.2
	if stun_t > 0.0:
		amp = 0.04
	elif state == "FEAST":
		amp = 0.12
		freq = 2.6
	elif v2 > 0.3:
		amp = 0.52 if state == "HUNT" else 0.28
		freq = 8.5 if state == "HUNT" else 4.4
	var sw := sin(rig_t * freq) * amp
	_rot_bone("arm_L_upper", Vector3(sw, 0, 0))
	_rot_bone("arm_R_upper", Vector3(-sw, 0, 0))
	_rot_bone("leg_L_upper", Vector3(-sw, 0, 0))
	_rot_bone("leg_R_upper", Vector3(sw, 0, 0))
	_rot_bone("arm_L_lower", Vector3(0.22 + absf(sw) * 0.45, 0, 0))
	_rot_bone("arm_R_lower", Vector3(0.22 + absf(sw) * 0.45, 0, 0))
	_rot_bone("leg_L_lower", Vector3(-absf(sw) * 0.55, 0, 0))
	_rot_bone("leg_R_lower", Vector3(-absf(sw) * 0.55, 0, 0))
	var lean := 0.30 if state == "HUNT" else (0.18 if state == "FEAST" else 0.06)
	_rot_bone("spine", Vector3(lean, 0, 0))
	_rot_bone("chest", Vector3(lean * 0.45, 0, 0))
	_rot_bone("head", Vector3(-lean * 0.7 + sin(rig_t * 1.7) * 0.05, 0, sin(rig_t * 0.9) * 0.08))
	_rot_bone("hips", Vector3(0, 0, sin(rig_t * freq * 0.5) * 0.10 * amp))
