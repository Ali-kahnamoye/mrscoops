extends Node
## Automated end-to-end self-test: drives the mission flow, abilities, captures screenshots.

var main = null
var fails: Array = []
var checks := 0

func _ready() -> void:
	call_deferred("_run_perf" if Cfg.perf else "_run")

func chk(cond: bool, msg: String) -> void:
	checks += 1
	if cond:
		print("[selftest] PASS ", msg)
	else:
		fails.append(msg)
		print("[selftest] FAIL ", msg)

func _wait(t: float) -> void:
	await get_tree().create_timer(t).timeout

func _run() -> void:
	print("[selftest] === START ===")
	await _wait(0.6)
	await Cfg.snap("01_menu")
	chk(main.game == null, "menu visible, no game yet")

	# ---- settings menu: graphics / fps / key mapping ----
	main.show_settings()
	await _wait(0.3)
	await Cfg.snap("01b_settings")
	chk(Settings.ACTIONS.size() == 11, "settings: 11 bindable actions")
	chk(InputMap.has_action("move_forward") and InputMap.has_action("sword") and InputMap.has_action("ability"), "settings: gameplay actions registered in InputMap")
	Settings.set_binding("flashlight", KEY_Z)
	var evs: Array = InputMap.action_get_events("flashlight")
	chk(evs.size() == 1 and evs[0] is InputEventKey and (evs[0] as InputEventKey).physical_keycode == KEY_Z, "settings: rebinding flashlight -> Z updates InputMap")
	chk(Settings.code_label(KEY_Z) == "Z" and Settings.code_label(-1) == "Mouse Left", "settings: key labels")
	Settings.reset_bindings()
	var evs2: Array = InputMap.action_get_events("flashlight")
	chk(evs2.size() == 1 and (evs2[0] as InputEventKey).physical_keycode == KEY_F, "settings: reset keys restores defaults")
	Settings.cycle_preset()
	chk(Settings.graphics_preset == 0 and main.env.environment.get("ssao_enabled") == false and main.env.environment.get("glow_enabled") == true and main.env.environment.get("volumetric_fog_enabled") == false, "settings: Low preset keeps glow, disables SSAO + volumetric fog (v23 preset table)")
	Settings.cycle_preset()
	Settings.cycle_preset()
	chk(Settings.graphics_preset == 2 and main.env.environment.get("ssao_enabled") == true and main.env.environment.get("ssr_enabled") == true and main.env.environment.get("ssil_enabled") == true, "settings: High preset enables SSAO + SSR + SSIL")
	main.show_menu()
	await _wait(0.2)

	main.show_charselect()
	await _wait(0.3)
	await Cfg.snap("02_charselect")

	main.start_game(0)
	await _wait(0.5)
	var g = main.game
	if g != null and g.in_safe:
		g._enter_plant()
	chk(g != null, "game instance created")
	chk(g.player != null and g.scoops != null, "player + scoops exist")
	chk(g.scoops.glb_model != null, "Blender GLB villain model loaded")
	chk(g.player.hero.get_child_count() > 0, "Blender GLB hero model attached")
	chk(g.phase == "FORMULA", "starts in FORMULA phase")

	# InputMap actions actually drive gameplay + rebinding works live
	var fl_before: bool = g.player.flashlight.visible
	var evk := InputEventKey.new()
	evk.physical_keycode = int(Settings.bindings["flashlight"])
	evk.pressed = true
	Input.parse_input_event(evk)
	await _wait(0.2)
	chk(g.player.flashlight.visible != fl_before, "input action 'flashlight' toggles the light in game")
	Settings.set_binding("flashlight", KEY_Z)
	var fl2: bool = g.player.flashlight.visible
	var evz := InputEventKey.new()
	evz.physical_keycode = KEY_Z
	evz.pressed = true
	Input.parse_input_event(evz)
	await _wait(0.2)
	chk(g.player.flashlight.visible != fl2, "rebound key Z fires the 'flashlight' action")
	Settings.reset_bindings()

	await Cfg.snap("03_spawn")

	# third-person hero model (the 4 characters are real 3D playable characters)
	g.player.toggle_third_person()
	await _wait(0.3)
	chk(g.player.third_person and g.player.hero.visible, "third-person mode shows the hero model")
	await Cfg.snap("03b_third_person")
	g.player.toggle_third_person()
	chk(not g.player.third_person and not g.player.hero.visible, "back to first-person hides the hero model")

	# ---- v11: rigged hero (18-bone skeleton + 8 clips) + first-person rigged tool ----
	chk(g.player.hero_anim != null and g.player.hero_anim.has_animation("Walk") and g.player.hero_anim.has_animation("Run"), "rigged hero AnimationPlayer has Walk + Run clips")
	chk(g.player.hero_skel != null and g.player.hero_skel.get_bone_count() >= 18, "hero skeleton has 18+ bones (legs, arms, spine, head)")
	chk(g.player.hero_anim.has_animation("Idle") and g.player.hero_anim.has_animation("Start") and g.player.hero_anim.has_animation("Stop") and g.player.hero_anim.has_animation("Turn") and g.player.hero_anim.has_animation("Interact") and g.player.hero_anim.has_animation("Hit"), "hero clips: Idle/Start/Stop/Turn/Interact/Hit present")
	chk(g.player.walk_nat > 1.0 and g.player.run_nat > 1.5, "stride measurement gives natural walk/run speeds (%.2f / %.2f m/s)" % [g.player.walk_nat, g.player.run_nat])
	var torch_parts := 0
	for c in g.player.viewmodel.get_children():
		if c is GeometryInstance3D and c.visible:
			torch_parts += 1
	chk(g.player.viewmodel != null and torch_parts >= 8 and g.player.flashlight != null and g.player.flashlight.position.z < -0.5, "procedural handheld flashlight + gloved hand viewmodel (%d parts, beam in front of the lens)" % torch_parts)
	chk(Cfg.prop_count > 100, "modular kit props spawned (%d GLB props)" % Cfg.prop_count)
	chk(g.interactables["formula"].has_model and g.interactables["ice1"].has_model and g.interactables["secret1"].has_model, "pickups use detailed GLB item models")
	chk(g.interactables["bell"].has_model and g.interactables["lever"].has_model and g.interactables["hatch"].has_model and g.interactables["trap_console"].has_model, "bell / lever / hatch / consoles use GLB models")
	chk(g.scoops.glb_model != null, "villain GLB still present")

	# live movement test: drive the real input actions in third person and sample the skeleton
	g.scoops.stun_t = 999.0
	g.player.global_position = g.world.cp(15, 12, 0.1)
	g.player.yaw = -PI * 0.5
	g.player.rotation.y = g.player.yaw
	g.player.toggle_third_person()
	await _wait(0.3)
	var fi: int = g.player.hero_skel.find_bone("Foot.L")
	var ti: int = g.player.hero_skel.find_bone("Thigh.L")
	Input.action_press("move_forward")
	await _wait(0.45)
	var z1: float = g.player.hero_skel.get_bone_global_pose(fi).origin.z
	var q1: Quaternion = g.player.hero_skel.get_bone_pose_rotation(ti)
	await _wait(0.22)
	var z2: float = g.player.hero_skel.get_bone_global_pose(fi).origin.z
	var q2: Quaternion = g.player.hero_skel.get_bone_pose_rotation(ti)
	chk(g.player.anim_state == "Walk", "move_forward drives the hero into the Walk state")
	chk(absf(z1 - z2) > 0.03, "foot bone travels during the walk cycle (%.3f m) — real skeletal animation" % absf(z1 - z2))
	chk(q1.angle_to(q2) > 0.12, "thigh joint rotates during the walk cycle (%.2f rad)" % q1.angle_to(q2))
	chk(absf(g.player.hero_anim.speed_scale - clamp(g.player._speed_now / g.player.walk_nat, 0.55, 1.75)) < 0.05, "animation speed is matched to ground speed")
	await Cfg.snap("03c_hero_walk")
	Input.action_press("sprint")
	await _wait(0.95)
	chk(g.player.anim_state == "Run" and g.player._speed_now > 5.2, "sprint drives the hero into the Run state (speed %.1f)" % g.player._speed_now)
	await Cfg.snap("03d_hero_run")
	Input.action_release("sprint")
	Input.action_release("move_forward")
	await _wait(0.8)
	chk(g.player.anim_state == "Idle", "releasing the keys returns the hero to Idle")
	g.player.toggle_third_person()
	g.player.stamina = 100.0
	# pickup closeup: CHILLBITE cup resting on the storage floor with its glow ring
	g.player.global_position = g.world.cp(13, 10, 0.1)
	g.player.yaw = 0.0
	g.player.rotation.y = 0.0
	g.player.head.rotation.x = -0.32
	await _wait(0.45)
	await Cfg.snap("03e_pickup_chillbite")
	g.player.head.rotation.x = 0.0
	g.player.global_position = g.world.cp(11, 13, 0.1)
	g.player.yaw = -PI * 0.5
	g.player.rotation.y = g.player.yaw
	await _wait(0.2)

	# --- v8 abilities: decoy clone / spirit blade / ghost veil / alarm clock ---
	g.player.set_character(0)
	g.player.cd_left = 0.0
	g.player._do_ability()
	chk(g.decoy != null and g.scoops.decoy == g.decoy, "Decoy Clone: clone spawned + linked to scoops")
	g.scoops.stun_t = 0.0
	g.scoops.attack_cd = 0.0
	g.scoops.teleport_to(g.decoy.global_position + Vector3(0.9, 0.0, 0.0))
	g.scoops._set_state("HUNT")
	await _wait(0.5)
	chk(g.decoy == null, "scoops grabs the closer clone instead of the player")
	g.scoops.stun_t = 40.0
	g.scoops.teleport_to(g.world.cp(17, 12, 0.05))

	g.player.set_character(1)
	g.player.cd_left = 0.0
	g.player._do_ability()
	chk(g.sword_t > 0.0 and g.sword_view != null and g.sword_view.visible, "Spirit Blade: sword summoned")
	var fw: Vector3 = Vector3(-sin(g.player.yaw), 0.0, -cos(g.player.yaw))
	g.scoops.stun_t = 0.0
	g.scoops.attack_cd = 0.0
	g.scoops.hunter_t = 3.0
	g.scoops.teleport_to(g.player.global_position + fw * 2.5)
	g.sword_strike()
	chk(g.scoops.stun_t > 4.5, "blade hit stuns Mr. Scoops")
	chk(g.scoops.hunter_t <= 0.0, "blade hit cancels HUNTER MODE")
	chk(g.sword_swung and g.sword_t <= 0.0, "one strike per summon")
	chk(g.SWORD_RANGE >= 2.0 * g.scoops.REACH - 0.01, "sword reach is 2x the villain reach")
	g.scoops.stun_t = 40.0

	g.player.set_character(2)
	g.player.cd_left = 0.0
	g.player._do_ability()
	chk(g.player_invis_t > 0.0, "Ghost Veil: invisible timer on")
	g.scoops.teleport_to(g.player.global_position + fw * 4.0)
	chk(not g.scoops.can_see_player(), "invisible player cannot be seen")
	g.scoops.stun_t = 0.0
	g.scoops.attack_cd = 0.0
	g.player.hp = 3
	g.player.invuln = 0.0
	g.scoops.teleport_to(g.player.global_position + Vector3(0.8, 0.0, 0.0))
	await _wait(0.4)
	chk(g.player.hp < 3 or g.player.downed, "direct touch still hits while invisible")
	g.player.hp = 3
	g.player.downed = false
	g.player.down_timer = 0.0
	g.player.invuln = 0.0
	g.player_invis_t = 0.0
	g.scoops.stun_t = 40.0
	g.scoops._set_state("PATROL")
	g.scoops.teleport_to(g.world.cp(17, 12, 0.05))

	g.player.set_character(3)
	g.player.cd_left = 0.0
	g.player._do_ability()
	chk(g.clock_node != null and g.clock_delay > 0.0, "Alarm Clock thrown")
	g.scoops.stun_t = 0.0
	g.scoops.attack_cd = 99.0
	g.scoops._set_state("PATROL")
	await _wait(2.4)
	chk(g.scoops.state == "SUSPICIOUS", "clock ring pulls Mr. Scoops (SUSPICIOUS)")
	g.scoops.attack_cd = 0.0
	g.scoops.stun_t = 40.0

	g.scoops.hunter_next = 0.05
	g.scoops.stun_t = 0.0
	await _wait(0.4)
	chk(g.scoops.hunter_t > 0.0 and g.scoops.state == "HUNT", "HUNTER MODE enters on its timer")
	chk(g.scoops.HUNTER_SPEED > 4.8, "hunter speed is much faster than chase")
	g.scoops.hunter_off()
	chk(g.scoops.hunter_t <= 0.0, "hunter mode can be cancelled")
	g.scoops._set_state("PATROL")
	g.scoops.teleport_to(g.world.cp(17, 12, 0.05))
	g.scoops.stun_t = 40.0

	# mission flow through the same entry point the E-key uses
	g.use_interactable("checklist")
	chk(g.phase == "FORMULA", "checklist does not change the phase")
	g.use_interactable("milk")
	chk(g.phase == "FORMULA", "ingredients gated behind the formula")
	g.use_interactable("formula")
	chk(g.phase == "COLLECT", "formula -> COLLECT")
	g.use_interactable("milk")
	g.use_interactable("choc")
	g.use_interactable("core")
	chk(g.phase == "PRODUCTION", "3 ingredients -> PRODUCTION")
	g.use_interactable("power")
	chk(not g.flags["power"], "main power gated behind the FUSE")
	g.use_interactable("fuse")
	chk(g.flags["fuse"], "fuse picked")
	g.use_interactable("pipes")
	g.use_interactable("power")
	g.use_interactable("cooler")
	chk(g.phase == "TRAP", "3 line tasks -> TRAP")
	g.use_interactable("trap_console")
	chk(g.phase == "HATCH" and g.trap_ready, "trap console -> HATCH")
	g.use_interactable("hatch")
	chk(g.phase == "LURE", "hatch -> LURE")
	g.use_interactable("secret1")
	chk(g.secrets == 1, "golden scoop secret collected")

	# HP + revive loop: fast dose first (2 HP), then normal CHILLBITE (1 HP)
	g.fast_doses = 1
	g.player.hp = 1
	g.player.invuln = 0.0
	var before: int = g.chillbite
	g.knockdown_player()
	chk(g.player.downed == true, "knockdown at 0 HP puts the player down")
	g.try_revive()
	chk(g.player.downed == false and g.player.hp == 1, "FAST REVIVE dose -> revived with 1 HP (v19: single hit point)")
	chk(g.fast_doses == 0, "fast dose consumed")
	chk(g.chillbite == before, "fast dose does not consume CHILLBITE")
	g.use_interactable("ice1")
	var before2: int = g.chillbite
	g.player.hp = 1
	g.player.invuln = 0.0
	g.knockdown_player()
	g.try_revive()
	chk(g.player.downed == false and g.player.hp == 1, "CHILLBITE revive -> 1 HP")
	chk(g.chillbite == before2 - 1, "revive consumes 1 CHILLBITE")

	# noise -> suspicious
	g.scoops._set_state("PATROL")
	g.scoops.stun_t = 0.0
	g.scoops.hear_noise(g.scoops.global_position + Vector3(2, 0, 0), 6.0)
	chk(g.scoops.state == "SUSPICIOUS", "noise -> SUSPICIOUS")

	# screenshot: face Mr. Scoops in the hall (clear ability FX first)
	g.player_invis_t = 0.0
	g.sword_t = 0.0
	if g.sword_view != null:
		g.sword_view.visible = false
	g.clear_decoy()
	if g.clock_node != null:
		g.clock_node.queue_free()
		g.clock_node = null
	g.clock_delay = 0.0
	g.clock_ring_t = 0.0
	for b in g.beacons:
		if b["node"] != null:
			b["node"].queue_free()
	g.beacons.clear()
	var hp: Vector3 = g.world.cp(18, 12)
	g.player.global_position = Vector3(hp.x, 0.1, hp.z)
	g.scoops.stun_t = 6.0
	var sp: Vector3 = g.world.cp(18, 14)
	g.scoops.teleport_to(Vector3(sp.x, 0.05, sp.z))
	var dx: float = sp.x - g.player.global_position.x
	var dz: float = sp.z - g.player.global_position.z
	g.player.yaw = atan2(-dx, -dz)
	g.player.rotation.y = g.player.yaw
	g.player.head.rotation.x = 0.0
	# make Mr. Scoops face the camera so the sprite shows its FRONT view
	var tp: Vector3 = g.player.global_position - g.scoops.global_position
	g.scoops.rotation.y = atan2(tp.x, tp.z)
	g.scoops._update_sprite_view()
	await _wait(0.4)
	await Cfg.snap("04_scoops_closeup")

	# ability shot: Decoy Clone standing in the hall
	g.player.set_character(0)
	g.decoy_clone()
	await _wait(0.3)
	await Cfg.snap("04b_decoy_clone")
	g.clear_decoy()

	# v11 item / console closeups in the production hall
	g.player.global_position = g.world.cp(20, 13, 0.1)
	g.player.yaw = 0.0
	g.player.rotation.y = 0.0
	g.player.head.rotation.x = -0.12
	await _wait(0.35)
	await Cfg.snap("04c_item_bell")
	g.player.global_position = g.world.cp(15, 14, 0.1)
	g.player.yaw = 0.0
	g.player.rotation.y = 0.0
	g.player.head.rotation.x = -0.05
	await _wait(0.35)
	await Cfg.snap("04d_item_console")
	g.player.head.rotation.x = 0.0

	g.scoops.stun_t = 0.0
	g.scoops.teleport_to(g.world.cp(17, 12, 0.05))

	# lure + lever
	g.use_interactable("bell")
	chk(g.phase == "CHASE", "bell -> CHASE")
	chk(g.scoops.state == "LURED", "scoops is LURED by the bell")
	g.scoops.teleport_to(Vector3(g.hopper_world_pos.x, 0.05, g.hopper_world_pos.z + 2.0))
	chk(g.scoops_in_trap(), "scoops is inside the trap zone")
	g.use_interactable("lever")
	chk(g.phase == "ENDING", "lever with scoops in zone -> ENDING")
	chk(main.ending != null, "ending scene created")

	Engine.time_scale = 2.2
	if main.ending != null:
		await main.ending.finished
	Engine.time_scale = 1.0
	chk(true, "ending finished")
	await _wait(0.4)
	await Cfg.snap("13_back_to_menu")

	print("[selftest] fps=%d  (rss=%d MB)" % [int(Engine.get_frames_per_second()), int(OS.get_static_memory_usage() / 1048576.0)])
	print("[selftest] === RESULT: %s (%d checks, %d failed) ===" % ["OK" if fails.is_empty() else "FAILED", checks, fails.size()])
	for f in fails:
		print("[selftest]   failed: ", f)
	get_tree().quit(0 if fails.is_empty() else 1)


func _run_perf() -> void:
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	Engine.max_fps = 0
	print("[perf] vsync mode: ", DisplayServer.window_get_vsync_mode())
	await _wait(0.5)
	main.start_game(0)
	await _wait(1.0)
	var g = main.game
	if g != null and g.in_safe:
		g._enter_plant()
	g.scoops.stun_t = 9999.0
	g.player.can_move = false
	var spots := [["safe", 6, 11], ["corridor", 8, 11], ["mixing", 14, 8], ["hall", 16, 12], ["freezer", 27, 11]]
	for s in spots:
		var p: Vector3 = g.world.cp(int(s[1]), int(s[2]), 0.1)
		g.player.global_position = p
		g.player.rotation.y = -PI * 0.5
		g.player.yaw = g.player.rotation.y
		await _wait(1.4)
		var f0 := Engine.get_frames_drawn()
		var t0 := Time.get_ticks_msec()
		await _wait(2.5)
		var df := Engine.get_frames_drawn() - f0
		var dt := float(Time.get_ticks_msec() - t0) / 1000.0
		print("[perf] %s: %.1f fps" % [s[0], float(df) / dt])
	print("[perf] draw_calls: %d  objects: %d  primitives: %d" % [
		int(RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)),
		int(RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_OBJECTS_IN_FRAME)),
		int(RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME))])
	get_tree().quit(0)
