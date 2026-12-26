extends Node3D
## Gameplay scene: world, player, Mr. Scoops, mission state machine, interactables.

const WorldScript := preload("res://scripts/world.gd")
const PlayerScript := preload("res://scripts/player.gd")
const ScoopsScript := preload("res://scripts/scoops.gd")
const HudScript := preload("res://scripts/hud.gd")
const InteractableScript := preload("res://scripts/interactable.gd")
const EndingScript := preload("res://scripts/ending.gd")

var main = null
var world = null
var player = null
var scoops = null
var hud = null
var ending = null
var machine_root: Node3D = null
var machine_glow = null

var char_index := 0
var phase := "FORMULA"
var flags := {}
var chillbite := 1
var chocmilk := 0
var interactables := {}
var bell_world_pos := Vector3.ZERO
var hopper_world_pos := Vector3.ZERO
var hall_reds: Array = []
var bell_cooldown := 0.0
var dead := false
var trap_ready := false
var bell_rung := false
var saw_cd := 0.0
var hud_tick := 0.0
var secrets := 0
var hum_player = null

# --- Gemini-proposal abilities state ---
var cryo_time := 0.0
var echo_time := 0.0
var volt_time := 0.0
var fast_doses := 0
var cryo_aura: MeshInstance3D = null
var beacons: Array = []

# --- v8: new ability state + hunter mode mirrors ---
var player_invis_t := 0.0
var decoy: Node3D = null
var decoy_t := 0.0
var sword_t := 0.0
var sword_swung := false
var sword_view: Node3D = null
var clock_node: Node3D = null
var clock_pos := Vector3.ZERO
var clock_delay := 0.0
var clock_ring_t := 0.0
var clock_tick := 0.0
var _last_phase_sig := ""
# --- v13: LAN co-op ---
var net_mode := false
var net_is_host := false
var net_client_stopped := false
var net_avatars := {}
var net_remote := {}
var net_hit_cd := {}
var net_invis := {}
var net_snap_t := 0.0
var net_taken_t := 0.0
var net_state_t := 0.0
var net_taken_sent := {}
var _net_red_on := false
# --- v14: game-feel juice (awesome-gamedev-skills/game-feel: trauma shake, hit-stop, FOV punch)
var trauma := 0.0
var fov_punch := 0.0
var _hitstop_seq := 0
# --- v15: safe room + plant gate ---
var in_safe := true
var gate_it = null
var gate_panels: Array = []
var gate_blocker: StaticBody3D = null
# --- v16: records / team HUD ---
var run_time := 0.0
var hits_taken := 0
var blade_stun_done := false
var net_team := {}
# --- v17: state-driven ambience + hunt lights ---
var amb_base: AudioStreamPlayer
var amb_hunt: AudioStreamPlayer
var amb_steps: AudioStreamPlayer
var amb_feast: AudioStreamPlayer
var hunt_fx := 0.0
var feast_fx := 0.0
var hunt_flick_t := 0.0
var hunt_flick_on := true
var mus_calm: AudioStreamPlayer
var mus_sus: AudioStreamPlayer
var mus_hunt: AudioStreamPlayer
var mus_feast: AudioStreamPlayer
var mus_w := [0.0, 0.0, 0.0, 0.0]

const SWORD_RANGE := 3.4   # 2x Mr. Scoops' reach (1.7 m)

const HOPPER_CELL := Vector2i(18, 12)
const BELL_CELL := Vector2i(20, 15)
const TRAP_RADIUS := 6.0

func _ready() -> void:
	flags = {"formula": false, "milk": false, "choc": false, "core": false,
		"pipes": false, "power": false, "cooler": false, "fuse": false, "hatch": false}

	world = WorldScript.new()
	world.build(self)
	world.apply_graphics(Settings.graphics_preset)

	hopper_world_pos = world.cp(HOPPER_CELL.x, HOPPER_CELL.y)
	bell_world_pos = world.cp(BELL_CELL.x, BELL_CELL.y)

	# low machine hum loop
	hum_player = AudioStreamPlayer.new()
	hum_player.stream = Cfg.sfx("hum")
	hum_player.volume_db = -26.0
	add_child(hum_player)
	hum_player.play()

	# --- player ---
	player = PlayerScript.new()
	player.game = self
	player.yaw = -PI * 0.5
	player.set_character(char_index)
	add_child(player)
	player.global_position = world.cp(6, 11, 0.1)
	player.yaw = PI * 0.5
	player.rotation.y = player.yaw

	# --- HUD ---
	hud = HudScript.new()
	add_child(hud)
	hud.visible = true

	# --- Mr. Scoops ---
	scoops = ScoopsScript.new()
	scoops.world = world
	scoops.game = self
	add_child(scoops)
	scoops.global_position = world.cp(17, 12, 0.05)

	_spawn_interactables()
	_setup_environment_props()
	_spawn_seats()
	_spawn_safe_room()
	_net_setup()
	_audio_setup()
	if scoops != null and not (net_mode and not net_is_host):
		scoops.set_physics_process(false)
	_update_hud()

func _spawn_interactables() -> void:
	# formula book (STORAGE)
	_mk_it("formula", "Read the CHILLBITE formula book", Vector2i(20, 21), Vector3(0.45, 0.6, 0.35), Cfg.C_CREAM, true, 1.05)
	# lobby checklist (reusable)
	_mk_it("checklist", "Read the SHIFT CHECKLIST", Vector2i(11, 15), Vector3(0.4, 0.55, 0.25), Cfg.C_BUTTER, true, 1.05)
	# ingredients
	_mk_it("milk", "Pick up SPECIAL MILK", Vector2i(29, 12), Vector3(0.4, 0.55, 0.4), Color(0.92, 0.95, 1.0), true, 1.05)
	_mk_it("choc", "Pick up THICK CHOCOLATE", Vector2i(15, 8), Vector3(0.4, 0.5, 0.4), Cfg.C_CHOCOLATE, true, 1.05)
	_mk_it("core", "Take the COOLING CORE", Vector2i(32, 9), Vector3(0.5, 0.5, 0.5), Color(0.4, 0.9, 1.0), true, 1.05)
	# fuse for the main breaker (BREAK ROOM)
	_mk_it("fuse", "Pick up the FUSE", Vector2i(14, 2), Vector3(0.22, 0.4, 0.22), Color(1.0, 0.75, 0.3), true, 1.05)
	# consoles
	_mk_it("pipes", "Connect the transfer pipes", Vector2i(21, 19), Vector3(0.9, 1.2, 0.4), Color(0.9, 0.55, 0.2), false, 0.6, 0.15)
	_mk_it("power", "Switch on MAIN POWER", Vector2i(12, 3), Vector3(0.9, 1.2, 0.4), Color(0.5, 1.0, 0.6), false, 0.6, 0.15)
	_mk_it("cooler", "Repair the COOLING UNIT", Vector2i(32, 13), Vector3(0.9, 1.2, 0.4), Color(0.5, 0.85, 1.0), false, 0.6, 0.15)
	_mk_it("trap_console", "Set the machine to STANDBY", Vector2i(15, 12), Vector3(0.9, 1.2, 0.4), Cfg.C_BRAND_RED, false, 0.6, 0.15)
	_mk_it("hatch", "Open the intake HATCH", Vector2i(19, 14), Vector3(0.8, 0.6, 0.8), Color(0.85, 0.35, 0.35), false, 0.5, 0.2)
	_mk_it("bell", "Ring the ice-cream BELL", Vector2i(20, 15), Vector3(0.55, 0.55, 0.4), Cfg.C_GOLD, false, 1.15, 0.3)
	_mk_it("lever", "PULL THE INTAKE LEVER", Vector2i(17, 15), Vector3(0.4, 1.4, 0.3), Cfg.C_BRAND_RED, false, 0.7, 0.25)
	# golden scoop secrets
	_mk_it("secret1", "Take the GOLDEN SCOOP", Vector2i(12, 2), Vector3(0.34, 0.42, 0.34), Cfg.C_GOLD, true, 1.15, 0.7)
	_mk_it("secret2", "Take the GOLDEN SCOOP", Vector2i(26, 14), Vector3(0.34, 0.42, 0.34), Cfg.C_GOLD, true, 1.15, 0.7)
	_mk_it("secret3", "Take the GOLDEN SCOOP", Vector2i(22, 22), Vector3(0.34, 0.42, 0.34), Cfg.C_GOLD, true, 1.15, 0.7)
	_mk_it("secret4", "Take the GOLDEN SCOOP", Vector2i(15, 20), Vector3(0.34, 0.42, 0.34), Cfg.C_GOLD, true, 1.15, 0.7)
	_mk_it("secret5", "Take the GOLDEN SCOOP", Vector2i(18, 8), Vector3(0.34, 0.42, 0.34), Cfg.C_GOLD, true, 1.15, 0.7)
	# revive items: CHILLBITE ice creams + chocolate milks across both wings
	var ices := [[11, 10], [19, 10], [25, 9], [28, 14], [16, 17], [14, 19], [20, 19]]
	for i in ices.size():
		_mk_it("ice%d" % (i + 1), "Pick up CHILLBITE ice cream", Vector2i(ices[i][0], ices[i][1]),
			Vector3(0.32, 0.36, 0.32), Color(0.97, 0.93, 0.85), true, 1.05)
	var milks := [[10, 8], [20, 8], [21, 17], [24, 15]]
	for i in milks.size():
		_mk_it("cm%d" % (i + 1), "Pick up CHILLBITE chocolate milk", Vector2i(milks[i][0], milks[i][1]),
			Vector3(0.28, 0.5, 0.28), Cfg.C_CHOCOLATE, true, 1.05)

const ITEM_MODELS := {
	"formula": "item_book", "checklist": "item_checklist", "milk": "item_milk", "choc": "item_choc",
	"core": "item_core", "fuse": "item_fuse", "pipes": "item_console", "power": "item_console",
	"cooler": "item_console", "trap_console": "item_console", "hatch": "item_hatch",
	"bell": "item_bell", "lever": "item_lever",
}
const ITEM_PREFIX := [["secret", "item_golden_scoop"], ["ice", "item_chillbite"], ["cm", "item_chocmilk"]]

func _item_model(id: String) -> String:
	if ITEM_MODELS.has(id):
		return "res://assets/models/%s.glb" % ITEM_MODELS[id]
	for p in ITEM_PREFIX:
		if id.begins_with(str(p[0])):
			return "res://assets/models/%s.glb" % str(p[1])
	return ""

func _mk_it(id: String, label: String, cell: Vector2i, size: Vector3, color: Color, bob: bool = false, y: float = 1.0, emis: float = 0.0) -> void:
	var it = InteractableScript.new()
	add_child(it)
	var mpath := _item_model(id)
	if mpath != "" and ResourceLoader.exists(mpath):
		# detailed Blender model resting on the floor; collider tuned per item
		var csize := Vector3(0.34, 0.40, 0.34)
		var cy := 0.20
		match id:
			"choc":
				csize = Vector3(0.22, 0.16, 0.16); cy = 0.08
			"milk":
				csize = Vector3(0.18, 0.34, 0.18); cy = 0.17
			"core":
				csize = Vector3(0.20, 0.38, 0.20); cy = 0.19
			"fuse":
				csize = Vector3(0.12, 0.16, 0.12); cy = 0.08
			"pipes", "power", "cooler", "trap_console":
				csize = Vector3(0.80, 1.0, 0.54); cy = 0.50
			"hatch":
				csize = Vector3(0.86, 0.88, 0.30); cy = 0.42
			"lever":
				csize = Vector3(0.40, 1.25, 0.36); cy = 0.62
			"bell":
				csize = Vector3(0.50, 1.12, 0.50); cy = 0.56
		it.setup_model(id, label, mpath, 1.0, world.cp(cell.x, cell.y, 0.02), bob, color, csize, cy)
		if id == "bell":
			it.add_pedestal(0.76, 0.46, Color(0.34, 0.36, 0.39))
		interactables[id] = it
		return
	it.setup(id, label, size, color, world.cp(cell.x, cell.y, y), bob, emis)
	interactables[id] = it

func _setup_environment_props() -> void:
	machine_root = Node3D.new()
	add_child(machine_root)
	var hx := hopper_world_pos.x
	var hz := hopper_world_pos.z

	# main machine body (north of the hall)
	Cfg.box(machine_root, Vector3(6.5, 3.0, 2.6), Vector3(hx, 1.5, hz - 3.2), Color(0.55, 0.57, 0.62), true)
	Cfg.box(machine_root, Vector3(5.6, 0.7, 0.2), Vector3(hx, 2.3, hz - 1.85), Cfg.C_BRAND_RED, false, 0.4)
	# hopper funnel
	Cfg.cyl(machine_root, 2.3, 1.0, 1.4, Vector3(hx, 1.7, hz - 0.6), Color(0.62, 0.64, 0.68))
	Cfg.cyl(machine_root, 1.0, 1.3, 0.8, Vector3(hx, 0.4, hz), Color(0.5, 0.52, 0.56), false)
	# top pipe
	Cfg.cyl(machine_root, 0.25, 0.25, 3.4, Vector3(hx, 3.2, hz - 4.0), Color(0.5, 0.5, 0.55))

	# machine green glow (off until the ending)
	machine_glow = Cfg.omni(machine_root, Vector3(hx, 2.9, hz - 1.5), Color(0.3, 1.0, 0.4), 0.0, 16.0)

	# red emergency lights (off until the trap)
	hall_reds.append(Cfg.omni(machine_root, Vector3(hx - 4.0, 3.0, hz - 1.0), Color(1.0, 0.12, 0.1), 0.0, 16.0))
	hall_reds.append(Cfg.omni(machine_root, Vector3(hx + 4.0, 3.0, hz - 1.0), Color(1.0, 0.12, 0.1), 0.0, 16.0))

	# signage
	var l3 := Label3D.new()
	l3.text = "CHILLBITE"
	l3.font_size = 120
	l3.pixel_size = 0.006
	l3.modulate = Cfg.C_BRAND_RED
	l3.position = Vector3(hx, 3.05, hz - 4.45)
	add_child(l3)
	var l4 := Label3D.new()
	l4.text = "100% NATURAL — EXTRA FRESH!"
	l4.font_size = 48
	l4.pixel_size = 0.005
	l4.modulate = Cfg.C_CREAM
	l4.position = Vector3(hx, 2.62, hz - 4.45)
	add_child(l4)

func _update_hud() -> void:
	if hud == null:
		return
	hud.set_objectives(_objective_lines())
	var zone: String = world.zone_name_at_pos(player.global_position)
	var alert_txt: String = scoops.state
	if scoops.hunter_t > 0.0:
		alert_txt = "HUNTER MODE %ds" % int(ceil(scoops.hunter_t))
	elif player_invis_t > 0.0:
		alert_txt = str(scoops.state) + " (you are invisible)"
	var stats_txt := "CHILLBITE x%d   Choc milk x%d   Doses x%d   Golden %d/5\nLocation: %s\nAlert: %s" % [
		chillbite, chocmilk, fast_doses, secrets, zone, alert_txt]
	if net_mode:
		stats_txt += "\nTEAM  " + _team_line()
	hud.set_stats(stats_txt)
	hud.set_vitals("HP %d/1   STAMINA %s" % [player.hp, _stamina_bar(player.stamina)])

func _stamina_bar(st: float) -> String:
	var n := int(clamp(st / 100.0, 0.0, 1.0) * 10.0)
	return "|".repeat(n) + ".".repeat(10 - n)

func _objective_lines() -> Array:
	var out: Array = []
	if in_safe:
		out.append("SAFE ROOM — loading dock, outside the plant")
		out.append("Mr. Scoops cannot reach you here.")
		out.append("Press [E] at the red GATE to enter the plant — the shift starts there.")
		return out
	var f = flags
	match phase:
		"FORMULA":
			out.append("[ ] Find the CHILLBITE formula book — RECIPE ROOM (basement)")
		"COLLECT":
			out.append("[x] Formula book read")
			out.append(("[x] " if f["milk"] else "[ ] ") + "SPECIAL MILK — RECIPE ROOM (basement)")
			out.append(("[x] " if f["choc"] else "[ ] ") + "THICK CHOCOLATE — MIXING BAY")
			out.append(("[x] " if f["core"] else "[ ] ") + "COOLING CORE — BLAST CELL")
		"PRODUCTION":
			out.append("Start the production line:")
			out.append(("[x] " if f["pipes"] else "[ ] ") + "Connect the transfer pipes — BOILER ROOM (basement)")
			out.append(("[x] " if f["fuse"] else "[ ] ") + "Find the FUSE — OFFICE (mezzanine)")
			out.append(("[x] " if f["power"] else "[ ] ") + "Switch on main power — OFFICE (mezzanine)")
			out.append(("[x] " if f["cooler"] else "[ ] ") + "Repair the cooling unit — FREEZER (rack D)")
		"TRAP":
			out.append("Set the machine to STANDBY — console in the FILLING HALL")
		"HATCH":
			out.append("Open the intake HATCH — left of the hopper")
		"LURE":
			out.append("Ring the ice-cream BELL to lure Mr. Scoops — FILLING HALL")
		"CHASE":
			out.append("Lure Mr. Scoops into the intake zone, then PULL THE LEVER")
		_:
			out.append("...")
	return out

func danger() -> float:
	match phase:
		"FORMULA":
			return 0.0
		"COLLECT":
			return 0.15
		"PRODUCTION":
			return 0.35
		"TRAP":
			return 0.55
		"HATCH":
			return 0.65
		"LURE":
			return 0.75
		"CHASE":
			return 0.95
	return 0.5

func emit_noise(pos: Vector3, radius: float) -> void:
	if in_safe:
		return
	if net_mode and not net_is_host:
		Net.send_noise(pos, radius)
		return
	if scoops != null:
		scoops.hear_noise(pos, radius)

func on_scoops_saw_player() -> void:
	if saw_cd <= 0.0:
		saw_cd = 6.0
		hud.message("HE SEES YOU — RUN!", 2.0)

func use_interactable(id: String) -> void:
	if dead:
		return
	if net_mode and not net_is_host:
		Net.request_interact(id)
		return
	if id == "gate":
		_enter_plant()
		return
	if in_safe:
		hud.message("The plant is sealed. Open the gate first [E].", 1.8)
		return
	if not interactables.has(id):
		return
	var it = interactables[id]
	if it == null or it.used or not it.enabled:
		return

	match id:
		"checklist":
			sfx("beep")
			hud.message("WASD move · SHIFT sprint (loud!) · E interact · Q ability · LMB sword · F flashlight. Goal: formula → 3 ingredients → line → STANDBY → HATCH → BELL → LEVER.", 7.0)
			return
		"formula":
			if phase != "FORMULA":
				return
			it.disable()
			flags["formula"] = true
			phase = "COLLECT"
			emit_noise(player.global_position, 6.0)
			sfx("pickup")
			hud.message("FORMULA FOUND — collect 3 ingredients: SPECIAL MILK, THICK CHOCOLATE, COOLING CORE", 4.0)
			_update_hud()
		"milk", "choc", "core":
			if phase != "COLLECT":
				hud.message("Find the formula book first — it's in the RECIPE ROOM (basement).", 2.0)
				return
			it.disable()
			flags[id] = true
			emit_noise(player.global_position, 5.0)
			sfx("pickup")
			var nm = {"milk": "SPECIAL MILK", "choc": "THICK CHOCOLATE", "core": "COOLING CORE"}
			hud.message("Collected: " + nm[id], 2.0)
			_check_collect()
			_update_hud()
		"fuse":
			it.disable()
			flags["fuse"] = true
			emit_noise(player.global_position, 4.0)
			sfx("pickup")
			hud.message("FUSE found — the main breaker can be switched on now.", 2.2)
			_update_hud()
		"pipes", "power", "cooler":
			if phase != "PRODUCTION":
				hud.message("Not yet — follow the objectives.", 1.8)
				return
			if id == "power" and not flags["fuse"]:
				hud.message("The main breaker is missing a FUSE — look in the OFFICE (mezzanine).", 2.2)
				return
			it.disable()
			flags[id] = true
			emit_noise(player.global_position, 6.0)
			sfx("beep")
			hud.message("Done: " + it.label, 2.0)
			_check_production()
			_update_hud()
		"trap_console":
			if phase != "TRAP":
				hud.message("The console is locked. (Finish the production line first.)", 2.2)
				return
			it.disable()
			trap_ready = true
			phase = "HATCH"
			_set_red_lights(true)
			sfx("beep")
			hud.message("STANDBY — the machine hums. Now open the intake HATCH (left of the hopper).", 4.0)
			_update_hud()
		"hatch":
			if phase != "HATCH":
				hud.message("The intake hatch is locked. (Set the machine to STANDBY first.)", 2.2)
				return
			it.disable()
			flags["hatch"] = true
			phase = "LURE"
			emit_noise(player.global_position, 6.0)
			sfx("beep")
			hud.message("Intake HATCH is open! Ring the ice-cream BELL to lure Mr. Scoops!", 4.0)
			_update_hud()
		"bell":
			if phase != "LURE" and phase != "CHASE":
				hud.message("The bell is locked. (Open the intake hatch first.)", 2.2)
				return
			if bell_cooldown > 0.0:
				return
			bell_cooldown = 3.0
			bell_rung = true
			_lure_scoops()
			sfx("bell")
			hud.message("DING! DING! He's coming to the Production Hall!", 3.0)
			phase = "CHASE"
			_set_red_lights(true)
			_update_hud()
		"lever":
			if phase != "CHASE":
				hud.message("The lever is locked. (Set the trap to STANDBY first.)", 2.2)
				return
			if scoops_in_trap():
				sfx("alarm")
				_start_ending()
			else:
				hud.message("Not yet — lure Mr. Scoops into the intake zone (ring the BELL)!", 2.5)
		_:
			if id.begins_with("secret"):
				it.disable()
				secrets += 1
				sfx("pickup")
				hud.message("GOLDEN SCOOP secret %d / 5 !" % secrets, 2.5)
				_update_hud()
			elif id.begins_with("ice"):
				it.disable()
				chillbite += 1
				emit_noise(player.global_position, 4.0)
				sfx("pickup")
				hud.message("+1 CHILLBITE ice cream (revive item)", 2.0)
				_update_hud()
			elif id.begins_with("cm"):
				it.disable()
				chocmilk += 1
				emit_noise(player.global_position, 4.0)
				sfx("pickup")
				hud.message("+1 CHILLBITE chocolate milk (revive item)", 2.0)
				_update_hud()

func sfx(sname: String) -> void:
	var ply := AudioStreamPlayer.new()
	ply.stream = Cfg.sfx(sname)
	ply.volume_db = -6.0
	add_child(ply)
	ply.play()
	ply.finished.connect(ply.queue_free)

# ---------------- Gemini-proposed abilities ----------------

func _mk_beacon(pos: Vector3, color: Color, duration: float) -> void:
	var mi := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 0.12
	cm.bottom_radius = 0.12
	cm.height = 6.0
	mi.mesh = cm
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = color
	m.no_depth_test = true
	mi.material_override = m
	mi.position = Vector3(pos.x, 3.0, pos.z)
	add_child(mi)
	beacons.append({"node": mi, "t": duration})

func _update_beacons(delta: float) -> void:
	for i in range(beacons.size() - 1, -1, -1):
		var b = beacons[i]
		b["t"] -= delta
		if b["t"] <= 0.0:
			if b["node"] != null:
				b["node"].queue_free()
			beacons.remove_at(i)

func _next_objective_id() -> String:
	match phase:
		"FORMULA":
			return "formula"
		"COLLECT":
			for k in ["milk", "choc", "core"]:
				if not flags[k]:
					return k
		"PRODUCTION":
			if not flags["pipes"]:
				return "pipes"
			if not flags["fuse"]:
				return "fuse"
			if not flags["power"]:
				return "power"
			if not flags["cooler"]:
				return "cooler"
		"TRAP":
			return "trap_console"
		"HATCH":
			return "hatch"
		"LURE":
			return "bell"
		"CHASE":
			return "lever"
	return ""

func volt_scan() -> void:
	volt_time = 12.0
	var oid := _next_objective_id()
	if oid != "" and interactables.has(oid):
		_mk_beacon(interactables[oid].global_position, Color(1.0, 0.85, 0.3), 12.0)
	hud.message("CIRCUIT SCAN — beacon on the next objective!", 2.5)
	if phase == "PRODUCTION" and not flags["pipes"] and not interactables["pipes"].used:
		interactables["pipes"].disable()
		flags["pipes"] = true
		hud.message("CIRCUIT SCAN — transfer pipes auto-connected!", 2.5)
		_check_production()
		_update_hud()
	sfx("beep")

func cryo_pulse() -> void:
	cryo_time = 8.0
	if cryo_aura == null:
		cryo_aura = MeshInstance3D.new()
		var sm := SphereMesh.new()
		sm.radius = 1.1
		sm.height = 2.2
		cryo_aura.mesh = sm
		var m := StandardMaterial3D.new()
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.albedo_color = Color(1.0, 0.45, 0.15, 0.55)
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.no_depth_test = true
		cryo_aura.material_override = m
		add_child(cryo_aura)
	cryo_aura.visible = true
	for pp in world.puddle_pos:
		_mk_beacon(pp, Color(1.0, 0.55, 0.25), 8.0)
	hud.message("THERMAL PULSE — heat aura + melt zones visible through walls!", 2.5)
	sfx("beep")

func echo_decoy() -> void:
	echo_time = 10.0
	var fwd := Vector3(-sin(player.yaw), 0.0, -cos(player.yaw))
	var p: Vector3 = player.global_position + fwd * 8.0
	if not world.is_floor(world.cell_of(p).x, world.cell_of(p).y):
		p = player.global_position + fwd * 3.0
	_mk_beacon(p, Color(0.7, 0.8, 1.0), 5.0)
	if scoops != null:
		scoops.hear_noise(p, 100.0)
	hud.message("FALSE ECHO — he is investigating the decoy sound! (hearing radius 13 m)", 2.5)
	sfx("bell")

func cocoa_distill() -> void:
	if fast_doses >= 2:
		hud.message("FAST REVIVE doses are full (2/2).", 2.0)
		return
	if chillbite <= 0 and chocmilk <= 0:
		hud.message("No CHILLBITE to distil — find an ice cream cup or chocolate milk!", 2.0)
		return
	if chillbite > 0:
		chillbite -= 1
	else:
		chocmilk -= 1
	fast_doses += 1
	sfx("beep")
	hud.message("EMERGENCY DISTILL — FAST REVIVE dose ready (%d/2) — revives with +2 HP" % fast_doses, 2.5)
	_update_hud()

# ---------------- v8 abilities ----------------

func _player_fwd() -> Vector3:
	return Vector3(-sin(player.yaw), 0.0, -cos(player.yaw))

func decoy_clone() -> void:
	clear_decoy()
	var fwd := _player_fwd()
	var p: Vector3 = player.global_position + fwd * 1.6
	if not world.is_floor(world.cell_of(p).x, world.cell_of(p).y):
		p = player.global_position
	decoy = Node3D.new()
	add_child(decoy)
	decoy.global_position = Vector3(p.x, 0.0, p.z)
	var dm := Cfg.spawn_model("res://assets/models/%s.glb" % str(Cfg.CHARACTERS[player.char_idx]["id"]), decoy, 1.9)
	if dm == null:
		var spr := Sprite3D.new()
		spr.texture = load("res://assets/sprites/%s_front.png" % str(Cfg.CHARACTERS[player.char_idx]["id"]))
		spr.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		spr.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
		spr.shaded = false
		spr.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR
		spr.pixel_size = 1.9 / 512.0
		spr.position.y = 0.95
		decoy.add_child(spr)
	decoy.rotation.y = player.yaw
	var dm_anim: AnimationPlayer = Cfg.find_anim_player(dm)
	if dm_anim != null and dm_anim.has_animation("Idle"):
		dm_anim.get_animation("Idle").loop_mode = Animation.LOOP_LINEAR
		dm_anim.play("Idle")
	Cfg.cyl(decoy, 0.5, 0.5, 0.03, Vector3(0, 0.02, 0), Color(0.55, 0.85, 1.0), 0.6)
	decoy_t = 12.0
	scoops.decoy = decoy
	hud.message("DECOY CLONE — he can't tell which one is you!", 2.5)
	sfx("beep")

func clear_decoy() -> void:
	if decoy != null and is_instance_valid(decoy):
		decoy.queue_free()
	decoy = null
	decoy_t = 0.0
	if scoops != null:
		scoops.decoy = null

func on_decoy_eaten() -> void:
	clear_decoy()
	hud.message("He grabbed the CLONE — use the seconds!", 2.5)
	sfx("hit")

func spirit_blade() -> void:
	sword_t = 6.0
	sword_swung = false
	if sword_view == null:
		_build_sword_view()
	sword_view.visible = true
	hud.message("SPIRIT BLADE — LMB to strike (1 hit, reach %.1f m)" % SWORD_RANGE, 3.0)
	sfx("beep")

func _build_sword_view() -> void:
	sword_view = Node3D.new()
	player.viewmodel.add_child(sword_view)
	sword_view.position = Vector3(0.24, -0.18, -0.52)
	sword_view.rotation_degrees = Vector3(-22.0, 8.0, -16.0)
	Cfg.box(sword_view, Vector3(0.035, 0.86, 0.014), Vector3(0, 0.30, 0), Color(0.75, 0.9, 1.0), false, 0.85)
	Cfg.box(sword_view, Vector3(0.17, 0.035, 0.05), Vector3(0, -0.145, 0), Cfg.C_GOLD, false, 0.25)
	Cfg.cyl(sword_view, 0.022, 0.022, 0.2, Vector3(0, -0.26, 0), Color(0.12, 0.1, 0.09))
	Cfg.sphere(sword_view, 0.035, Vector3(0, -0.37, 0), Cfg.C_GOLD, 0.4)
	for c in sword_view.get_children():
		if c is GeometryInstance3D:
			c.layers = 2

func sword_strike() -> void:
	if in_safe:
		hud.message("Nothing to fight out here. Open the plant gate first.", 1.8)
		return
	if sword_t <= 0.0 or sword_swung:
		return
	sword_swung = true
	if sword_view != null:
		var t := create_tween()
		t.tween_property(sword_view, "rotation:z", deg_to_rad(55.0), 0.10)
		t.tween_property(sword_view, "rotation:z", deg_to_rad(-95.0), 0.16)
		t.tween_callback(func(): if sword_view != null: sword_view.visible = false)
	var fwd := _player_fwd()
	var to: Vector3 = scoops.global_position - player.global_position
	to.y = 0.0
	var dist := to.length()
	var hit: bool = dist <= SWORD_RANGE and (dist < 0.9 or fwd.dot(to.normalized()) > 0.15)
	if hit and scoops != null:
		scoops.stun_t = 5.0
		scoops.hunter_off(30.0)
		scoops._cancel_antic()
		scoops._set_state("PATROL")
		sfx("hit")
		add_trauma(0.6)
		hit_stop(0.09)
		fov_punch = 7.0
		blade_stun_done = true
		hud.message("SPIRIT BLADE HIT — Mr. Scoops is STUNNED, HUNTER MODE cancelled!", 3.0)
	else:
		sfx("beep")
		hud.message("SPIRIT BLADE — missed (reach %.1f m)" % SWORD_RANGE, 2.0)
	sword_t = 0.0

func ghost_veil() -> void:
	player_invis_t = 7.0
	if scoops != null and scoops.state == "HUNT":
		scoops.lost_t = 2.5
	hud.message("GHOST VEIL — invisible for 7s (don't touch him!)", 2.5)
	sfx("beep")

func alarm_clock() -> void:
	var fwd := _player_fwd()
	var land: Vector3 = player.global_position + fwd * 6.0
	for dd in [6.0, 4.5, 3.0, 1.8]:
		var p: Vector3 = player.global_position + fwd * float(dd)
		if world.is_floor(world.cell_of(p).x, world.cell_of(p).y):
			land = p
			break
	land = world.center_of_cell(world.cell_of(land))
	if clock_node != null and is_instance_valid(clock_node):
		clock_node.queue_free()
	clock_node = Node3D.new()
	add_child(clock_node)
	clock_node.global_position = Vector3(land.x, 0.05, land.z)
	var body := Cfg.cyl(clock_node, 0.15, 0.15, 0.10, Vector3(0, 0.17, 0), Cfg.C_BRAND_RED)
	body.rotation_degrees = Vector3(90, 0, 0)
	Cfg.cyl(clock_node, 0.115, 0.115, 0.02, Vector3(0, 0.17, 0.06), Cfg.C_CREAM)
	Cfg.sphere(clock_node, 0.05, Vector3(-0.12, 0.33, 0), Cfg.C_GOLD, 0.35)
	Cfg.sphere(clock_node, 0.05, Vector3(0.12, 0.33, 0), Cfg.C_GOLD, 0.35)
	Cfg.box(clock_node, Vector3(0.03, 0.08, 0.03), Vector3(-0.09, 0.03, 0), Color(0.15, 0.15, 0.17))
	Cfg.box(clock_node, Vector3(0.03, 0.08, 0.03), Vector3(0.09, 0.03, 0), Color(0.15, 0.15, 0.17))
	clock_pos = clock_node.global_position
	clock_delay = 2.0
	clock_ring_t = 0.0
	clock_tick = 0.0
	hud.message("ALARM CLOCK thrown — it rings in 2s and pulls him there!", 2.2)
	sfx("beep")

func _update_alarm(delta: float) -> void:
	if clock_node == null or not is_instance_valid(clock_node):
		clock_node = null
		return
	if clock_delay > 0.0:
		clock_delay -= delta
		clock_node.rotation.z = sin(clock_delay * 22.0) * 0.25
		if clock_delay <= 0.0:
			clock_ring_t = 6.0
			clock_tick = 0.0
			sfx("alarm")
			hud.message("ALARM CLOCK RINGING — Mr. Scoops is coming to it!", 2.5)
	elif clock_ring_t > 0.0:
		clock_ring_t -= delta
		clock_tick -= delta
		clock_node.rotation.z = sin(clock_ring_t * 30.0) * 0.35
		if clock_tick <= 0.0:
			clock_tick = 0.7
			if scoops != null:
				scoops.hear_noise(clock_pos, 100.0)
			_mk_beacon(clock_pos + Vector3(0, 0.45, 0), Color(1.0, 0.55, 0.2), 0.45)
		if clock_ring_t <= 0.0:
			clock_node.queue_free()
			clock_node = null

func _check_collect() -> void:
	if flags["milk"] and flags["choc"] and flags["core"]:
		phase = "PRODUCTION"
		hud.message("All 3 ingredients collected! Start the production line: PIPES, POWER, COOLING.", 4.5)

func _check_production() -> void:
	if flags["pipes"] and flags["power"] and flags["cooler"]:
		phase = "TRAP"
		hud.message("Line is ready! Set the machine to STANDBY — console by the machine in the FILLING HALL.", 4.5)

func _lure_scoops() -> void:
	if scoops != null:
		scoops.lure()

func scoops_in_trap() -> bool:
	if scoops == null:
		return false
	var dx: float = scoops.global_position.x - hopper_world_pos.x
	var dz: float = scoops.global_position.z - hopper_world_pos.z
	return sqrt(dx * dx + dz * dz) <= TRAP_RADIUS

func _set_red_lights(on: bool) -> void:
	for l in hall_reds:
		l.light_energy = 1.4 if on else 0.0

func knockdown_player() -> void:
	var p = player
	if p.dead or p.downed or p.invuln > 0.0:
		return
	p.hp -= 1
	sfx("hit")
	_jumpscare()
	add_trauma(0.45)
	hits_taken += 1
	fov_punch = 5.0
	hit_stop(0.05)
	if p.hp <= 0:
		p.hp = 0
		p.downed = true
		p.down_timer = 15.0
		p.velocity = Vector3.ZERO
		if p.has_method("play_hit"):
			p.play_hit()
		hud.message("MR. SCOOPS GOT YOU — EAT CHILLBITE (E) TO REVIVE!", 3.0)
	else:
		p.invuln = 2.2
		if p.has_method("play_hit"):
			p.play_hit()
		hud.message("OUCH! HP %d/1 — RUN!" % p.hp, 2.0)

func try_revive() -> void:
	if not player.downed:
		return
	if fast_doses > 0:
		fast_doses -= 1
		player.downed = false
		player.down_timer = 0.0
		player.invuln = 4.0
		player.hp = 1
		sfx("revive")
		hud.message("FAST REVIVE! (Cocoa-Medic dose — back on your feet at 1 HP)", 2.5)
		if scoops.state == "HUNT":
			scoops._set_state("SEARCH")
		_update_hud()
		return
	if chillbite + chocmilk <= 0:
		hud.message("No CHILLBITE left... find an ice cream cup or chocolate milk!", 2.0)
		return
	if chillbite > 0:
		chillbite -= 1
	else:
		chocmilk -= 1
	player.downed = false
	player.down_timer = 0.0
	player.invuln = 4.0
	player.hp = 1
	sfx("revive")
	hud.message("REVIVED! (CHILLBITE — the taste of life)", 2.5)
	if scoops.state == "HUNT":
		scoops._set_state("SEARCH")
	_update_hud()

func player_died() -> void:
	if dead:
		return
	if net_mode and not net_is_host:
		# co-op: a teammate pulls you up instead of a game over
		player.downed = false
		player.down_timer = 0.0
		player.hp = 1
		player.invuln = 3.0
		hud.message("A teammate pulled you up!  HP 1/1", 2.5)
		return
	dead = true
	if not Cfg.selftest:
		Profile.on_death()
	player.dead = true
	hud.show_dead()
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE

func choco_slam() -> void:
	if scoops == null:
		return
	if scoops.global_position.distance_to(player.global_position) <= 12.0:
		scoops.teleport_to(world.cp(17, 12, 0.05))
		scoops.stun_t = 5.0
		scoops._set_state("PATROL")
		hud.message("CHOCO SLAM! Mr. Scoops is knocked back to the BOILER ROOM.", 3.0)
	else:
		hud.message("CHOCO SLAM missed — he's too far.", 2.0)

func wally_snack() -> void:
	chillbite = min(chillbite + 1, 5)
	_update_hud()
	hud.message("WAFER SNACK — +1 CHILLBITE revive cup", 2.5)

func _start_ending() -> void:
	phase = "ENDING"
	if not Cfg.selftest and not Cfg.perf:
		Profile.complete_run({"time": run_time, "coop": net_mode, "golden": secrets, "hits": hits_taken, "blade": blade_stun_done})
	player.can_move = false
	input_stop()
	if hum_player != null:
		hum_player.stop()
	ending = EndingScript.new()
	ending.game = self
	ending.main = main
	main.add_child(ending)
	main.ending = ending
	ending.finished.connect(main._on_ending_finished)
	ending.start()
	if net_mode and net_is_host:
		Net.send_event("ending")

func input_stop() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		if event.is_action_pressed("restart") and dead:
			if main != null:
				main.start_game(char_index)
		elif event.physical_keycode == KEY_ESCAPE and phase != "ENDING":
			# v13: ESC opens the pause menu (handled by pause_menu.gd; this branch is a fallback)
			if main != null and main.pause_menu != null and not main.pause_menu.open:
				main.pause_menu.toggle()

func _process(delta: float) -> void:
	if world != null:
		world.tick_flicker(delta)
	var real_dt: float = delta / maxf(Engine.time_scale, 0.001)   # decay on real time, even during hit-stop
	trauma = maxf(trauma - 1.8 * real_dt, 0.0)
	fov_punch = maxf(fov_punch - 22.0 * real_dt, 0.0)
	if not in_safe and phase != "ENDING" and phase != "CREDITS" and phase != "QC":
		run_time += real_dt
	_update_audio(delta)
	if net_mode and not net_is_host:
		_net_client_tick(delta)
	if dead:
		return
	if bell_cooldown > 0.0:
		bell_cooldown -= delta
	if saw_cd > 0.0:
		saw_cd -= delta

	# interaction prompt
	if player.downed:
		hud.set_prompt("")
		hud.show_downed("DOWNED!  press E to eat CHILLBITE (%d)  —  %.0fs" % [chillbite + chocmilk, max(0.0, player.down_timer)])
	elif player.cur_target != null:
		hud.set_prompt("[E] " + player.cur_target.label)
		hud.hide_downed()
	elif player.sit:
		hud.set_prompt("[E] Stand up")
		hud.hide_downed()
	elif player.cur_seat != null:
		hud.set_prompt("[E] Sit down")
		hud.hide_downed()
	else:
		hud.set_prompt("")
		hud.hide_downed()

	# ability timers + thermal aura
	if cryo_time > 0.0:
		cryo_time -= delta
		if cryo_aura != null and scoops != null:
			cryo_aura.global_position = scoops.global_position + Vector3(0, 1.15, 0)
			var s := 0.9 + 0.12 * sin(cryo_time * 9.0)
			cryo_aura.scale = Vector3(s, s, s)
		if cryo_time <= 0.0 and cryo_aura != null:
			cryo_aura.visible = false
	if echo_time > 0.0:
		echo_time -= delta
	if volt_time > 0.0:
		volt_time -= delta
	if echo_time > 0.0:
		hud.set_radar("FALSE ECHO — Mr. Scoops hearing radius: 13 m (sprint) / 4.5 m (walk)")
	elif cryo_time > 0.0:
		hud.set_radar("THERMAL PULSE — heat aura + melt zones visible through walls")
	# --- v8 ability timers ---
	if player_invis_t > 0.0:
		player_invis_t -= delta
	if decoy != null:
		decoy_t -= delta
		if decoy_t <= 0.0:
			clear_decoy()
			hud.message("Decoy clone faded.", 1.5)
	if sword_t > 0.0:
		sword_t -= delta
		if sword_t <= 0.0 and sword_view != null and not sword_swung:
			sword_view.visible = false
			hud.message("Spirit blade faded.", 1.5)
	if not (net_mode and not net_is_host):
		_update_alarm(delta)
	if phase != _last_phase_sig:
		_last_phase_sig = phase
		if scoops != null and phase != "ENDING" and not (net_mode and not net_is_host):
			scoops.on_progress()
	# v8 hint line overrides old ability hints
	if player_invis_t > 0.0:
		hud.set_radar("GHOST VEIL — invisible for %.0fs (don't touch him!)" % max(0.0, player_invis_t))
	elif sword_t > 0.0:
		hud.set_radar("SPIRIT BLADE — LMB to strike (reach %.1f m)" % SWORD_RANGE)
	elif decoy != null:
		hud.set_radar("DECOY CLONE active — %.0fs" % max(0.0, decoy_t))
	elif clock_node != null and clock_ring_t > 0.0:
		hud.set_radar("ALARM CLOCK RINGING — he is coming to it!")
	elif clock_node != null and clock_delay > 0.0:
		hud.set_radar("ALARM CLOCK — rings in %.1fs" % max(0.0, clock_delay))
	elif echo_time <= 0.0 and cryo_time <= 0.0:
		hud.set_radar("")
	_update_beacons(delta)

	# ability label
	var c: Dictionary = Cfg.CHARACTERS[char_index]
	if player.cd_left > 0.0:
		hud.set_ability("Q — %s  (%.0fs)" % [c["ability"], player.cd_left])
	else:
		hud.set_ability("Q — %s  [READY]" % c["ability"])

	# throttled HUD refresh
	hud_tick -= delta
	if hud_tick <= 0.0:
		hud_tick = 0.15
		_update_hud()

	# v13: co-op snapshot broadcast (host) / avatar lerp (client)
	if net_mode:
		if net_is_host:
			_net_host_tick(delta)
		else:
			_net_lerp_avatars(delta)

# ---------------------------------------------------------------- v14 juice helpers
func add_trauma(a: float) -> void:
	trauma = clampf(trauma + a, 0.0, 1.0)

func hit_stop(t: float) -> void:
	# freeze-frame: 40-60 ms medium, 100-150 ms large (game-feel tier table)
	if t <= 0.0:
		return
	_hitstop_seq += 1
	var seq := _hitstop_seq
	Engine.time_scale = 0.05
	get_tree().create_timer(t, true, false, true).timeout.connect(func():
		if seq == _hitstop_seq:
			Engine.time_scale = 1.0)

func _exit_tree() -> void:
	Engine.time_scale = 1.0

# =====================================================================
# v13: seats + LAN co-op
# =====================================================================
func _spawn_seats() -> void:
	# [cell_x, cell_y, yaw_deg] — chairs in break room, control room, lab, lobby, packaging, warehouse
	var seats := [[6, 12, -90.0], [5, 12, -90.0], [10, 11, -90.0], [12, 12, 180.0], [12, 3, 180.0], [10, 3, 180.0], [20, 22, 0.0], [19, 22, 180.0], [26, 10, -90.0], [28, 10, 90.0], [16, 15, 0.0], [17, 15, 180.0]]
	for sdef in seats:
		_mk_seat(Vector2i(int(sdef[0]), int(sdef[1])), float(sdef[2]))

func _mk_seat(cell: Vector2i, yaw_deg: float) -> void:
	var p: Vector3 = world.cp(cell.x, cell.y)
	var root := StaticBody3D.new()
	root.collision_layer = 2
	root.collision_mask = 0
	root.position = Vector3(p.x, 0.0, p.z)
	root.rotation.y = deg_to_rad(yaw_deg)
	root.add_to_group("seat")
	var cs := CollisionShape3D.new()
	var sh := BoxShape3D.new()
	sh.size = Vector3(0.62, 0.95, 0.62)
	cs.shape = sh
	cs.position = Vector3(0, 0.475, 0)
	root.add_child(cs)
	var col := Color(0.20, 0.23, 0.29)
	var metal := Color(0.12, 0.13, 0.15)
	Cfg.box(root, Vector3(0.60, 0.08, 0.58), Vector3(0, 0.46, 0), col)          # seat pan
	Cfg.box(root, Vector3(0.60, 0.52, 0.07), Vector3(0, 0.76, 0.27), col)        # backrest
	Cfg.box(root, Vector3(0.06, 0.42, 0.06), Vector3(-0.25, 0.21, -0.24), metal)
	Cfg.box(root, Vector3(0.06, 0.42, 0.06), Vector3(0.25, 0.21, -0.24), metal)
	Cfg.box(root, Vector3(0.06, 0.80, 0.06), Vector3(-0.25, 0.40, 0.26), metal)
	Cfg.box(root, Vector3(0.06, 0.80, 0.06), Vector3(0.25, 0.40, 0.26), metal)
	add_child(root)

# ---------------------------------------------------------------- net helpers
func _player_flags(p) -> int:
	var f := 0
	if p.crouching:
		f |= 1
	if p.sit:
		f |= 2
	if player_invis_t > 0.0:
		f |= 4
	f |= (clampi(int(p.hp), 0, 3) << 4)
	if p.downed:
		f |= 64
	return f

func _net_setup() -> void:
	net_mode = Net.active()
	net_is_host = net_mode and Net.is_host()
	if not net_mode:
		return
	Net.snapshot_in.connect(_net_on_snapshot)
	Net.event_in.connect(_net_on_event)
	Net.interact_in.connect(_net_on_interact)
	Net.noise_in.connect(_net_on_noise)
	Net.state_in.connect(_net_on_state)
	Net.ability_in.connect(_net_on_ability)
	if not net_is_host:
		scoops.set_physics_process(false)
	net_avatars.clear()
	net_remote.clear()
	for pid in Net.players:
		if int(pid) == Net.my_id():
			continue
		_make_avatar(int(pid))

func _make_avatar(pid: int) -> Node3D:
	if net_avatars.has(pid):
		return net_avatars[pid]
	var ci: int = clampi(int(Net.players.get(pid, 0)), 0, Cfg.CHARACTERS.size() - 1)
	var idstr: String = str(Cfg.CHARACTERS[ci]["id"])
	var root := Node3D.new()
	add_child(root)
	var model: Node3D = Cfg.spawn_model("res://assets/models/%s.glb" % idstr, root, 1.9)
	if model == null:
		Cfg.box(root, Vector3(0.55, 1.7, 0.35), Vector3(0, 0.85, 0), Cfg.CHARACTERS[ci]["color"])
	var lb := Label3D.new()
	lb.text = "P%d · %s" % [pid, str(Cfg.CHARACTERS[ci]["name"])]
	lb.font_size = 44
	lb.pixel_size = 0.005
	lb.position = Vector3(0, 2.2, 0)
	lb.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	lb.modulate = Color(0.8, 0.95, 1.0)
	root.add_child(lb)
	root.position = world.cp(6, 11, 0.05)
	net_avatars[pid] = root
	net_remote[pid] = {"pos": root.position, "yaw": 0.0, "flags": 0}
	return root

func _net_host_tick(delta: float) -> void:
	for pid in net_hit_cd.keys():
		net_hit_cd[pid] = max(0.0, float(net_hit_cd[pid]) - delta)
	for pid in net_invis.keys():
		net_invis[pid] = max(0.0, float(net_invis[pid]) - delta)
	net_snap_t -= delta
	if net_snap_t <= 0.0:
		net_snap_t = 0.1
		var pl := {1: [player.global_position.x, player.global_position.y, player.global_position.z,
			player.yaw, _player_flags(player)]}
		for pid in net_remote:
			var r: Dictionary = net_remote[pid]
			var p: Vector3 = r["pos"]
			pl[pid] = [p.x, p.y, p.z, r["yaw"], r["flags"]]
		var team := {1: [int(player.hp), 1 if player.downed else 0]}
		for tpid in net_remote:
			var tfl: int = int(net_remote[tpid]["flags"])
			team[tpid] = [(tfl >> 4) & 3, 1 if (tfl & 64) != 0 else 0]
		net_team = team
		Net.send_snapshot({
			"team": team,
			"scoops": [scoops.global_position.x, scoops.global_position.y, scoops.global_position.z,
				scoops.rotation.y, scoops.state, 1 if scoops.hunter_t > 0.0 else 0, 1 if scoops.stun_t > 0.0 else 0],
			"state": [phase, flags.duplicate(), chillbite, chocmilk, secrets, dead, trap_ready, bell_rung,
				1 if _net_red_on else 0, 1 if in_safe else 0],
			"players": pl,
		})
		# host-side hit check against remote avatars (scoops AI still hunts the host player)
		if scoops != null and scoops.state == "HUNT" and scoops.stun_t <= 0.0:
			for pid in net_remote:
				if int(pid) == 1:
					continue
				var ppos: Vector3 = net_remote[pid]["pos"]
				if scoops.global_position.distance_to(ppos) < 1.75 and float(net_hit_cd.get(pid, 0.0)) <= 0.0:
					net_hit_cd[pid] = 2.5
					Net.send_event("hit", int(pid))
		# avatar lerp on the host
		for pid in net_avatars:
			var r2: Dictionary = net_remote.get(pid, {})
			if r2.is_empty():
				continue
			var node: Node3D = net_avatars[pid]
			node.position = node.position.lerp(r2["pos"], 0.45)
			node.rotation.y = lerp_angle(node.rotation.y, float(r2["yaw"]) + PI, 0.45)
	net_taken_t -= delta
	if net_taken_t <= 0.0:
		net_taken_t = 0.25
		for id in interactables:
			var it = interactables[id]
			if it == null:
				continue
			var gone: bool = it.used or (not it.enabled)
			if gone and not net_taken_sent.has(id):
				net_taken_sent[id] = true
				Net.send_event("taken", str(id))

func _net_client_tick(delta: float) -> void:
	net_state_t -= delta
	if net_state_t <= 0.0:
		net_state_t = 0.05
		Net.send_state(player.global_position, player.yaw, _player_flags(player))

func _net_lerp_avatars(delta: float) -> void:
	for pid in net_avatars:
		var r: Dictionary = net_remote.get(pid, {})
		if r.is_empty():
			continue
		var node: Node3D = net_avatars[pid]
		node.position = node.position.lerp(r["pos"], clamp(12.0 * delta, 0.0, 1.0))
		node.rotation.y = lerp_angle(node.rotation.y, float(r["yaw"]) + PI, clamp(10.0 * delta, 0.0, 1.0))

func _net_on_state(peer: int, pos: Vector3, yaw: float, flags: int) -> void:
	if not net_is_host:
		return
	net_remote[peer] = {"pos": pos, "yaw": yaw, "flags": flags}
	if not net_avatars.has(peer):
		_make_avatar(peer)

func _net_on_interact(peer: int, id: String) -> void:
	if not net_is_host:
		return
	if not interactables.has(id):
		return
	var it = interactables[id]
	if it == null or it.used or not it.enabled:
		return
	var pos: Vector3 = player.global_position
	if int(peer) != 1 and net_remote.has(peer):
		pos = net_remote[peer]["pos"]
	if pos.distance_to(it.global_position) > 6.5:
		return
	use_interactable(id)

func _net_on_noise(peer: int, pos: Vector3, radius: float) -> void:
	if net_is_host and scoops != null:
		scoops.hear_noise(pos, radius)

func _net_on_ability(peer: int, cid: int, pos: Vector3, fwd: Vector3) -> void:
	if not net_is_host:
		return
	var cid_s: String = str(Cfg.CHARACTERS[clampi(cid, 0, Cfg.CHARACTERS.size() - 1)]["id"])
	match cid_s:
		"volt":
			# decoy lure at the client's position
			if scoops != null:
				scoops.hear_noise(pos + fwd * 4.0, 26.0)
		"cryo":
			if scoops != null and scoops.global_position.distance_to(pos + fwd * 1.4) <= SWORD_RANGE + 1.2:
				scoops.stun_t = 5.0
				if scoops.state == "HUNT":
					scoops.hunter_off()
				Net.send_event("hud", ["P%d SPIRIT BLADE — STUNNED!" % int(peer), 2.0])
		"echo":
			net_invis[int(peer)] = 7.0
		"cocoa":
			if scoops != null:
				scoops.hear_noise(pos, 28.0)

func _net_on_snapshot(s: Dictionary) -> void:
	if net_is_host:
		return
	var sc: Array = s.get("scoops", [])
	if sc.size() >= 5 and scoops != null:
		var tp := Vector3(float(sc[0]), float(sc[1]), float(sc[2]))
		scoops.global_position = scoops.global_position.lerp(tp, 0.55)
		scoops.rotation.y = float(sc[3])
		scoops.state = str(sc[4])
	var st: Array = s.get("state", [])
	if st.size() >= 9:
		phase = str(st[0])
		flags = st[1]
		chillbite = int(st[2])
		chocmilk = int(st[3])
		secrets = int(st[4])
		dead = bool(st[5])
		trap_ready = bool(st[6])
		bell_rung = bool(st[7])
		var red: bool = int(st[8]) == 1
		if red != _net_red_on:
			_net_red_on = red
			_set_red_lights(red)
		if st.size() >= 10:
			in_safe = int(st[9]) == 1
	net_team = s.get("team", net_team)
	var pl: Dictionary = s.get("players", {})
	for pid_k in pl:
		var pid := int(pid_k)
		if pid == Net.my_id():
			continue
		var a: Array = pl[pid_k]
		if a.size() < 5:
			continue
		net_remote[pid] = {"pos": Vector3(float(a[0]), float(a[1]), float(a[2])), "yaw": float(a[3]), "flags": int(a[4])}
		if not net_avatars.has(pid):
			_make_avatar(pid)

func _net_on_event(ev: String, arg) -> void:
	match ev:
		"taken":
			if interactables.has(arg):
				var it = interactables[arg]
				if it != null and not it.used:
					it.disable()
		"hud":
			if arg is Array and arg.size() >= 2:
				hud.message(str(arg[0]), float(arg[1]))
		"sfx":
			sfx(str(arg))
		"ending":
			if phase != "ENDING":
				_start_ending()
		"hit":
			if int(arg) == Net.my_id():
				_net_client_hit()

func _net_client_hit() -> void:
	if player.downed or player.dead or player.invuln > 0.0:
		return
	player.hp -= 1
	player.invuln = 2.0
	sfx("hit")
	_jumpscare()
	add_trauma(0.45)
	hits_taken += 1
	fov_punch = 5.0
	hit_stop(0.05)
	if player.has_method("play_hit"):
		player.play_hit()
	if player.hp <= 0:
		player.hp = 0
		player.downed = true
		player.down_timer = 10.0
		player.velocity = Vector3.ZERO
		hud.message("MR. SCOOPS GOT YOU — a teammate will pull you up...", 3.0)
	else:
		hud.message("OUCH! HP %d/1 — RUN!" % player.hp, 2.0)

# =====================================================================
# v15: SAFE ROOM (loading dock) + plant gate
# =====================================================================
func _spawn_safe_room() -> void:
	var P := "res://assets/models/"
	var gx := 8.0 * Cfg.CELL            # v20 FROSTBITE: boundary between entry corridor (8,11) and the safe room (7,11)
	var gz := 11.5 * Cfg.CELL
	var root := Node3D.new()
	root.position = Vector3(gx, 0.0, gz)
	add_child(root)
	# two sliding steel panels that cover the 2.5 m doorway (blocking collider on layer 1)
	for side in [-1.0, 1.0]:
		var panel := Cfg.box(root, Vector3(0.14, 2.25, 1.18), Vector3(0.0, 1.125, side * 0.63), Color(0.20, 0.22, 0.25))
		panel.material_override = Cfg.mat(Color(0.20, 0.22, 0.25), 0.45)
		gate_panels.append(panel)
		# hazard stripe on each panel
		Cfg.box(panel, Vector3(0.17, 0.22, 1.0), Vector3(0.0, -0.3, 0.0), Cfg.C_BRAND_RED)
		# cross bars
		Cfg.box(panel, Vector3(0.17, 0.09, 1.0), Vector3(0.0, 0.25, 0.0), Color(0.30, 0.32, 0.34))
		Cfg.box(panel, Vector3(0.17, 0.09, 1.0), Vector3(0.0, -0.75, 0.0), Color(0.30, 0.32, 0.34))
	gate_blocker = StaticBody3D.new()
	gate_blocker.collision_layer = 1
	gate_blocker.collision_mask = 0
	var cs := CollisionShape3D.new()
	var sh := BoxShape3D.new()
	sh.size = Vector3(0.30, 2.4, 2.6)
	cs.shape = sh
	cs.position = Vector3(0.0, 1.2, 0.0)
	gate_blocker.add_child(cs)
	root.add_child(gate_blocker)
	# red warning lamp over the gate + sign
	var lamp := Cfg.omni(root, Vector3(0.0, 2.65, 0.0), Color(1.0, 0.25, 0.18), 2.2, 6.0)
	var sign := Label3D.new()
	sign.text = "PLANT ENTRY\nSEALED — [E] TO OPEN"
	sign.font_size = 52
	sign.pixel_size = 0.0042
	sign.position = Vector3(-0.12, 2.05, 0.0)
	sign.rotation.y = -PI * 0.5
	sign.modulate = Color(1.0, 0.55, 0.45)
	root.add_child(sign)
	# interactable (ray target, shows the [E] prompt)
	gate_it = InteractableScript.new()
	add_child(gate_it)
	gate_it.setup("gate", "ENTER THE PLANT — Mr. Scoops is waiting inside", Vector3(0.5, 2.1, 2.3), Color(1.0, 0.4, 0.3), Vector3(gx - 0.25, 1.05, gz), false, 0.35)
	interactables["gate"] = gate_it
	# hand-placed safe room dressing (decor8 skips this room)
	_spawn_prop(P + "kit_lockers.glb", world.cp(5, 10) + Vector3(0.0, 0.0, 0.9), PI, 1.0)
	_spawn_prop(P + "kit_lockers.glb", world.cp(6, 10) + Vector3(0.0, 0.0, 0.9), PI, 1.0)
	_spawn_prop(P + "vending_machine.glb", world.cp(7, 11) + Vector3(-0.9, 0.0, 0.0), PI * 0.5, 1.0)
	_spawn_prop(P + "item_console.glb", world.cp(7, 12) + Vector3(-0.9, 0.0, 0.0), -PI * 0.5, 1.1)
	_spawn_prop(P + "crate.glb", world.cp(4, 12) + Vector3(0.9, 0.0, -0.6), 0.4, 0.9)
	_spawn_prop(P + "crate.glb", world.cp(4, 12) + Vector3(0.2, 0.0, -0.7), 1.1, 0.75)
	_spawn_prop(P + "barrel.glb", world.cp(4, 11) + Vector3(0.8, 0.0, 0.6), 0.0, 1.0)
	_spawn_prop(P + "kit_panel.glb", world.cp(6, 10) + Vector3(0.0, 0.0, 1.12), PI, 1.0)
	_spawn_prop(P + "kit_vent.glb", world.cp(4, 12) + Vector3(0.5, 1.6, 1.0), 0.0, 1.0)
	_mk_seat(Vector2i(6, 12), -90.0)
	_mk_seat(Vector2i(5, 12), -90.0)

func _spawn_prop(path: String, pos: Vector3, rot_y: float = 0.0, sc: float = 1.0) -> void:
	var n = Cfg.spawn_prop(path, self, pos, rot_y, sc)
	_no_shadow_node(n)

func _no_shadow_node(n) -> void:
	if n == null:
		return
	for c in n.find_children("*", "GeometryInstance3D", true, false):
		(c as GeometryInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

func _enter_plant() -> void:
	if not in_safe:
		return
	in_safe = false
	if gate_it != null:
		gate_it.disable()
	if gate_blocker != null:
		gate_blocker.queue_free()
		gate_blocker = null
	for i in gate_panels.size():
		var pnl: MeshInstance3D = gate_panels[i]
		var dir := 1.0 if pnl.position.z > 0.0 else -1.0
		var tw := create_tween()
		tw.tween_property(pnl, "position:z", pnl.position.z + dir * 1.15, 0.55).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	sfx("beep")
	add_trauma(0.18)
	hud.message("The gate grinds open behind you. Mr. Scoops is listening...", 3.5)
	_update_hud()
	if scoops != null and not (net_mode and not net_is_host):
		scoops.set_physics_process(true)
		scoops.on_progress()

func _team_line() -> String:
	var parts: Array = []
	var keys: Array = net_team.keys()
	keys.sort()
	for k in keys:
		var v: Array = net_team[k]
		parts.append("P%d %s" % [int(k), ("DOWN" if int(v[1]) == 1 else "%d/1" % int(v[0]))])
	return "   ".join(parts)

# =====================================================================
# v17: ambient soundscape synced with Mr. Scoops' state + hunt light flicker
# =====================================================================
func _audio_setup() -> void:
	amb_base = _mk_loop("res://assets/audio/amb_plant.ogg", -16.0)
	amb_hunt = _mk_loop("res://assets/audio/amb_hunt.ogg", -52.0)
	amb_steps = _mk_loop("res://assets/audio/hunt_steps.ogg", -60.0)
	amb_feast = _mk_loop("res://assets/audio/amb_feast.ogg", -52.0)
	mus_calm = _mk_loop("res://assets/audio/mus_calm.ogg", -60.0)
	mus_sus = _mk_loop("res://assets/audio/mus_suspicious.ogg", -60.0)
	mus_hunt = _mk_loop("res://assets/audio/mus_hunt.ogg", -60.0)
	mus_feast = _mk_loop("res://assets/audio/mus_feast.ogg", -60.0)

func _mk_loop(path: String, db: float) -> AudioStreamPlayer:
	var p := AudioStreamPlayer.new()
	if ResourceLoader.exists(path):
		var st = load(path)
		if st is AudioStreamOggVorbis:
			st.loop = true
		p.stream = st
	p.volume_db = db
	add_child(p)
	if p.stream != null:
		p.play()
	return p

func on_scoops_feast() -> void:
	hud.message("Mr. Scoops is feeding — he has forgotten you, for now.", 3.5)

func _update_audio(delta: float) -> void:
	var hunting: bool = scoops != null and state_is_hunt()
	var feasting: bool = scoops != null and scoops.state == "FEAST"
	hunt_fx = move_toward(hunt_fx, 1.0 if hunting else 0.0, delta * 1.3)
	feast_fx = move_toward(feast_fx, 1.0 if feasting else 0.0, delta * 0.9)
	if amb_hunt != null:
		amb_hunt.volume_db = lerpf(-52.0, -7.0, hunt_fx)
	if amb_feast != null:
		amb_feast.volume_db = lerpf(-52.0, -9.0, feast_fx) - 14.0 * hunt_fx
	if amb_base != null:
		amb_base.volume_db = (-17.0 if in_safe else -14.0) - 3.0 * hunt_fx - 4.0 * feast_fx
	if amb_steps != null:
		var d: float = 999.0
		if scoops != null and player != null:
			d = player.global_position.distance_to(scoops.global_position)
		var v: float = clampf(1.0 - d / 85.0, 0.38, 1.0) * hunt_fx
		amb_steps.volume_db = lerpf(-62.0, -2.5, v)
		amb_steps.pitch_scale = lerpf(1.12, 0.86, clampf(d / 55.0, 0.0, 1.0))
	# v18: villain-mode music layers (calm / suspicious / hunt / feast)
	var mm := villain_music_mode()
	for i in 4:
		mus_w[i] = move_toward(float(mus_w[i]), 1.0 if i == mm else 0.0, delta * 0.55)
	var mus: Array = [mus_calm, mus_sus, mus_hunt, mus_feast]
	var mdb: Array = [-15.0, -12.0, -8.0, -13.0]
	var duck: float = -26.0 if in_safe else 0.0
	for i in 4:
		var pl = mus[i]
		if pl == null:
			continue
		var wgt: float = float(mus_w[i])
		pl.volume_db = lerpf(-60.0, float(mdb[i]) + duck, wgt) if wgt > 0.002 else -60.0
	if hunt_fx > 0.02 and world != null:
		_hunt_light_flicker(delta)
	elif world != null and not hunt_flick_on:
		hunt_flick_on = true
		_set_all_lights(1.0)

func state_is_hunt() -> bool:
	if scoops == null:
		return false
	return scoops.state == "HUNT"

func _set_all_lights(mult: float) -> void:
	for l in world.all_lights:
		if not is_instance_valid(l):
			continue
		var base: float = float(l.get_meta("be", -1.0))
		if base < 0.0:
			base = l.light_energy
			l.set_meta("be", base)
		l.light_energy = base * mult

func _hunt_light_flicker(delta: float) -> void:
	# the building's lights stutter and drop out while he is sprinting (flashlights unaffected)
	hunt_flick_t -= delta
	if hunt_flick_t > 0.0:
		return
	hunt_flick_t = randf_range(0.05, 0.16)
	var on: bool = randf() < lerpf(0.72, 0.45, hunt_fx)
	hunt_flick_on = on
	if on:
		_set_all_lights(randf_range(0.75, 1.05))
	else:
		_set_all_lights(randf_range(0.04, 0.18))
	if world != null:
		for f in world.flicker_lights:
			f["t"] = float(f["t"]) + 0.5

func villain_music_mode() -> int:
	# 0 calm (patrol) · 1 suspicious/search · 2 hunt · 3 feast
	if scoops == null:
		return 0
	match scoops.state:
		"HUNT":
			return 2
		"FEAST":
			return 3
		"SUSPICIOUS", "SEARCH":
			return 1
	return 0

# ---------------------------------------------------------------- v19: jump scare
func _jumpscare() -> void:
	if Cfg.selftest:
		return          # staged selftest screenshots stay clean
	var js = load("res://scripts/jumpscare.gd").new()
	js.name = "JumpScare"
	add_child(js)
	var sc := AudioStreamPlayer.new()
	if ResourceLoader.exists("res://assets/audio/js_screech.ogg"):
		sc.stream = load("res://assets/audio/js_screech.ogg")
	sc.volume_db = -1.0
	add_child(sc)
	sc.play()
	sc.finished.connect(sc.queue_free)
	add_trauma(0.85)
	fov_punch = 9.0
	hit_stop(0.07)
