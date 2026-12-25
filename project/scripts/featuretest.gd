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
				main.pause_menu.do_open()
				chk(main.pause_menu.open and main.pause_menu.visible and get_tree().paused, "pause menu opens + pauses the tree")
				main.pause_menu.close()
				chk(not main.pause_menu.open and not get_tree().paused, "pause menu resume un-pauses")
				busy = false
				t = 0.0
		2:
			if t > 0.4:
				print("[v13test] === RESULT: %s (%d passed, %d failed) ===" % ["OK" if fails.is_empty() else "FAILED", passes, fails.size()])
				get_tree().quit(0 if fails.is_empty() else 1)
				step = 3
