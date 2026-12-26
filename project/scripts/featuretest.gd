extends Node
## v13 feature test: crouch, sit/stand, pause menu. Run:
##   godot --path . -- --v13test
## Prints [v13test] PASS/FAIL lines and a RESULT summary, then quits.

var main = null
var fails: Array = []
var passes := 0
var t := 0.0
var step := 0
var busy := false

func chk(cond: bool, msg: String) -> void:
	if cond:
		passes += 1
		print("[v13test] PASS ", msg)
	else:
		fails.append(msg)
		print("[v13test] FAIL ", msg)

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS

func _process(delta: float) -> void:
	if main == null or busy:
		return
	t += delta
	match step:
		0:
			if t > 0.6:
				main.start_game(0)
				step = 1
				t = 0.0
		1:
			if t > 1.2 and main.game != null and main.game.player != null:
				busy = true
				step = 2
				var p = main.game.player
				var gm = main.game
				# --- v15: SAFE ROOM gate ---
				chk(gm.in_safe, "v15: player spawns in the SAFE ROOM (locked)")
				chk(gm.world.zone_name_at_pos(p.global_position) == "SAFE ROOM", "v15: spawn zone == SAFE ROOM")
				chk(not gm.scoops.is_physics_processing(), "v15: Mr. Scoops is inactive before you enter")
				var ph0: String = gm.phase
				gm.use_interactable("formula")
				chk(gm.phase == ph0 and not gm.interactables["formula"].used, "v15: objectives locked inside the safe room")
				chk(gm.interactables.has("gate"), "v15: gate interactable exists")
				await get_tree().process_frame
				await get_tree().process_frame
				var shot_path: String = OS.get_user_data_dir() + "/safe_room_spawn.png"
				get_viewport().get_texture().get_image().save_png(shot_path)
				print("[v13test] SNAP ", shot_path)
				gm.use_interactable("gate")
				chk(not gm.in_safe, "v15: gate use -> in_safe false")
				chk(gm.scoops.is_physics_processing(), "v15: Mr. Scoops activates once you enter")
				chk(gm.gate_blocker == null, "v15: gate barrier removed after opening")
				# --- v16: profile / settings pages
				chk(Profile != null and Profile.has_method("complete_run"), "v16: Profile autoload present")
				var unlocked: Array = Profile.complete_run({"time": 420.0, "coop": false, "golden": 5, "hits": 0, "blade": true}, false)
				chk(unlocked.size() >= 4, "v16: achievements unlock on a clean run (%d)" % unlocked.size())
				var vol0: float = Settings.master_volume
				Settings.master_volume = 0.5
				Settings.cycle_volume()
				chk(is_equal_approx(Settings.master_volume, 0.6), "v16: master volume cycles (0.5 -> 0.6)")
				Settings.master_volume = vol0
				Settings.apply_volume()
				chk(main.has_method("show_guide") and main.has_method("show_profile") and main.has_method("show_settings2"), "v16: guide / records / audio settings pages exist")
				# --- v17: gate fix / flashlight / rig / FEAST / ambience
				chk(gm.interactables["gate"].used, "v17: gate interactable removed after opening")
				chk(gm.in_safe == false, "v17: still inside the plant")
				p.set_flashlight(false)
				chk(not p.flashlight_on and not p.flashlight.visible, "v17: flashlight toggles off (lens + beam off)")
				for q in 3:
					await get_tree().process_frame
				get_viewport().get_texture().get_image().save_png(OS.get_user_data_dir() + "/fl_off.png")
				p.set_flashlight(true)
				chk(p.flashlight_on and p.flashlight.visible, "v17: flashlight toggles on")
				for q in 3:
					await get_tree().process_frame
				get_viewport().get_texture().get_image().save_png(OS.get_user_data_dir() + "/fl_on.png")
				var torch_parts := 0
				for c in p.viewmodel.get_children():
					if c is GeometryInstance3D and c.visible:
						torch_parts += 1
				chk(torch_parts >= 8, "v18.1: handheld flashlight viewmodel visible (%d parts)" % torch_parts)
				chk(p.flashlight.position.z < -0.52, "v18.1: beam origin sits in front of the lens (z=%.2f)" % p.flashlight.position.z)
				chk(p.vm_glb == null, "v18.1: old Cryo-Scan GLB viewmodel disabled")
				chk(gm.scoops.skel != null and gm.scoops.rig_bones.size() >= 10, "v17: Mr. Scoops skeleton bound (%d bones)" % gm.scoops.rig_bones.size())
				chk(gm.amb_base != null and gm.amb_base.stream != null, "v17: ambient loop loaded + playing")
				chk(gm.world.all_lights.size() > 4, "v17: world light list for hunt flicker (%d)" % gm.world.all_lights.size())
				gm.scoops.antic_t = 0.0
				gm.scoops._set_state("FEAST")
				gm.scoops.feast_t = 0.15
				chk(gm.scoops.state == "FEAST" and not gm.state_is_hunt(), "v17: FEAST state entered (post-kill relax)")
				await get_tree().create_timer(0.45).timeout
				chk(gm.scoops.state == "PATROL", "v17: FEAST ends -> back to PATROL")
				# --- v18: villain-mode music layers
				chk(gm.mus_calm != null and gm.mus_hunt != null and gm.mus_calm.stream != null and gm.mus_hunt.stream != null, "v18: villain-mode music layers loaded (calm/sus/hunt/feast)")
				chk(gm.mus_sus.stream != null and gm.mus_feast.stream != null, "v18: suspicious + feast music streams loaded")
				gm.scoops._set_state("HUNT")
				chk(gm.villain_music_mode() == 2, "v18: music mode HUNT")
				gm.scoops._set_state("SUSPICIOUS")
				chk(gm.villain_music_mode() == 1, "v18: music mode SUSPICIOUS/SEARCH")
				gm.scoops._set_state("PATROL")
				chk(gm.villain_music_mode() == 0, "v18: music mode CALM (patrol)")
				# --- v19: progress-driven hunter mode, hp 1, jump scare
				gm.phase = "FORMULA"
				var hi0: float = gm.scoops.hunter_interval()
				var ig0: float = gm.scoops.ignore_chance()
				gm.phase = "PRODUCTION"
				var hi_mid: float = gm.scoops.hunter_interval()
				gm.phase = "CHASE"
				var hi1: float = gm.scoops.hunter_interval()
				var ig1: float = gm.scoops.ignore_chance()
				gm.phase = "FORMULA"
				chk(hi0 >= 590.0 and hi1 <= 46.0 and hi_mid < hi0 and hi1 < hi_mid, "v19: hunter interval scales with progress (%.0fs start -> %.0fs mid -> %.0fs chase)" % [hi0, hi_mid, hi1])
				chk(is_equal_approx(ig0, 0.78) and ig1 <= 0.001, "v19: ignore chance fades with progress (%.2f -> %.2f)" % [ig0, ig1])
				chk(p.hp == 1, "v19: player has a single hit point (hp=1)")
				chk(ResourceLoader.exists("res://assets/audio/js_screech.ogg"), "v19: jump-scare screech loaded")
				gm._jumpscare()
				await get_tree().process_frame
				chk(gm.get_node_or_null("JumpScare") != null, "v19: jump-scare overlay spawns when Mr. Scoops catches you")
				await get_tree().create_timer(1.2).timeout
				chk(gm.get_node_or_null("JumpScare") == null, "v19: jump-scare overlay frees itself after ~1 s")
				# --- crouch
				var cap: CapsuleShape3D = p.capsule.shape
				p.set_crouch(true)
				chk(is_equal_approx(cap.height, 1.15) and is_equal_approx(p.head.position.y, 1.02), "crouch lowers capsule (1.15) + eye (1.02)")
				p.set_crouch(false)
				chk(is_equal_approx(cap.height, 1.8) and is_equal_approx(p.head.position.y, 1.62), "stand restores capsule 1.8 + eye 1.62")
				# --- seats exist
				var seats := get_tree().get_nodes_in_group("seat")
				chk(seats.size() >= 8, "seat nodes in the world: %d" % seats.size())
				# --- sit / stand
				if seats.size() > 0:
					var seat: Node3D = seats[0]
					p._sit_down(seat)
					chk(p.sit and is_equal_approx(p.head.position.y, 1.08), "sit: state + seated eye height 1.08")
					chk(p.global_position.distance_to(seat.global_position) < 0.2, "sit: player snapped to the seat")
					await get_tree().process_frame
					await get_tree().process_frame
					chk(p.global_position.distance_to(seat.global_position) < 0.25, "sit: physics keeps the player on the seat")
					p._stand_up()
					chk(not p.sit and is_equal_approx(p.head.position.y, 1.62), "stand up restores standing eye height")
				# --- game-feel juice (v14): trauma shake + hit-stop restore
				main.game.add_trauma(0.5)
				chk(main.game.trauma >= 0.49, "game-feel: trauma added (0.5)")
				main.game.hit_stop(0.05)
				chk(is_equal_approx(Engine.time_scale, 0.05), "game-feel: hit-stop sets Engine.time_scale 0.05")
				await get_tree().create_timer(0.45, true, false, true).timeout
				chk(is_equal_approx(Engine.time_scale, 1.0), "game-feel: hit-stop restores Engine.time_scale 1.0")
				chk(main.game.trauma <= 0.02, "game-feel: trauma decays to 0")
				# --- pause menu
				chk(main.pause_menu != null, "pause menu node exists")
				var esc := InputEventKey.new()
				esc.physical_keycode = KEY_ESCAPE
				esc.keycode = KEY_ESCAPE
				esc.pressed = true
				Input.parse_input_event(esc)
				await get_tree().process_frame
				await get_tree().process_frame
				chk(main.pause_menu.open and get_tree().paused, "v20.1: ESC key opens the pause menu (real key event)")
				var esc_up := InputEventKey.new()
				esc_up.physical_keycode = KEY_ESCAPE
				esc_up.keycode = KEY_ESCAPE
				esc_up.pressed = false
				Input.parse_input_event(esc_up)
				await get_tree().process_frame
				var esc2 := InputEventKey.new()
				esc2.physical_keycode = KEY_ESCAPE
				esc2.keycode = KEY_ESCAPE
				esc2.pressed = true
				Input.parse_input_event(esc2)
				await get_tree().process_frame
				await get_tree().process_frame
				chk(not main.pause_menu.open and not get_tree().paused, "v20.1: ESC again closes the pause menu")
				main.pause_menu.do_open()
				chk(main.pause_menu.open and main.pause_menu.visible and get_tree().paused, "pause menu opens + pauses the tree")
				main.open_settings_from_pause()
				chk(main._settings_from_pause and main._in_settings and get_tree().paused, "v18: settings open from pause, tree stays paused")
				chk(not main.pause_menu.panel.visible, "v18: pause panel hidden behind the settings page")
				main._settings_back()
				chk(not main._settings_from_pause and main.pause_menu.panel.visible and get_tree().paused, "v18: BACK returns to the pause panel, still paused")
				main.pause_menu.close()
				chk(not main.pause_menu.open and not get_tree().paused, "pause menu resume un-pauses")
				busy = false
				t = 0.0
		2:
			if t > 0.4:
				step = 3
				busy = true
				await _snap_page(main.show_guide, "v16_guide")
				await _snap_page(main.show_profile, "v16_records")
				await _snap_page(main.show_settings2, "v16_settings2")
				print("[v13test] === RESULT: %s (%d passed, %d failed) ===" % ["OK" if fails.is_empty() else "FAILED", passes, fails.size()])
				get_tree().quit(0 if fails.is_empty() else 1)

func _snap_page(cb: Callable, nm: String) -> void:
	cb.call()
	for i in 4:
		await get_tree().process_frame
	get_viewport().get_texture().get_image().save_png(OS.get_user_data_dir() + "/" + nm + ".png")
	print("[v13test] SNAP ", OS.get_user_data_dir() + "/" + nm + ".png")
