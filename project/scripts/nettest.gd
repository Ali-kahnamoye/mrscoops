extends Node
## v13 LAN 2-instance test (host + client on this machine):
##   host:   godot --path . -- --nettest-host
##   client: godot --path . -- --nettest-client=127.0.0.1
## Host picks character 0, client character 2; the client teleports next to the FORMULA
## book and requests the pickup; the host applies it and both check phase == COLLECT.

var main = null
var role := "host"
var cli_ip := "127.0.0.1"
var t := 0.0
var step := 0
var fails: Array = []
var passes := 0

func chk(cond: bool, msg: String) -> void:
	if cond:
		passes += 1
		print("[nettest:%s] PASS %s" % [role, msg])
	else:
		fails.append(msg)
		print("[nettest:%s] FAIL %s" % [role, msg])

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS

func _finish() -> void:
	print("[nettest:%s] === RESULT: %s (%d passed, %d failed) ===" % [role, "OK" if fails.is_empty() else "FAILED", passes, fails.size()])
	get_tree().quit(0 if fails.is_empty() else 1)
	step = 99

func _process(delta: float) -> void:
	if main == null or step == 99:
		return
	t += delta
	if t > 90.0:
		chk(false, "timeout at step %d" % step)
		_finish()
		return
	if role == "host":
		_host(delta)
	else:
		_client(delta)

func _host(_d: float) -> void:
	match step:
		0:
			if t > 0.5:
				Net.host()
				Net.set_my_char(0)
				chk(Net.is_host(), "hosting on UDP %d" % Net.PORT)
				step = 1
				t = 0.0
		1:
			if Net.players.size() >= 2 and Net.can_start():
				chk(true, "client joined + chose a character (players=%s)" % str(Net.players))
				Net.start_game()
				step = 2
				t = 0.0
		2:
			if main.game != null and main.game.net_mode and t > 0.15:
				chk(main.game.net_is_host, "host game running in net mode")
				if main.game.in_safe:
					main.game._enter_plant()
				step = 3
				t = 0.0
		3:
			if main.game != null and main.game.net_remote.size() >= 1 and t > 1.0:
				chk(true, "host received client state (remote avatars: %d)" % main.game.net_avatars.size())
				step = 4
				t = 0.0
		4:
			if main.game != null and main.game.phase == "COLLECT":
				chk(true, "host applied the client's FORMULA pickup -> phase COLLECT")
				_finish()
			elif t > 14.0:
				chk(false, "host never saw phase COLLECT (phase=%s)" % (main.game.phase if main.game != null else "?"))
				_finish()

func _client(_d: float) -> void:
	match step:
		0:
			if t > 0.5:
				Net.my_char = 2
				Net.join(cli_ip)
				chk(Net.active() and not Net.is_host(), "connecting to %s:%d" % [cli_ip, Net.PORT])
				step = 1
				t = 0.0
		1:
			if main.game != null and main.game.net_mode:
				chk(not main.game.net_is_host, "client game started in net mode (char %d)" % main.game.char_index)
				chk(main.game.net_avatars.size() >= 1, "client sees host avatar (%d avatars)" % main.game.net_avatars.size())
				step = 2
				t = 0.0
			elif t > 20.0:
				chk(false, "no game start received within 20 s")
				_finish()
		2:
			if t > 0.6 and main.game.interactables.has("formula"):
				var it = main.game.interactables["formula"]
				main.game.player.global_position = it.global_position + Vector3(1.4, 0.05, 0.0)
				chk(true, "client teleported next to the formula book")
				step = 3
				t = 0.0
		3:
			if t > 0.7:
				Net.request_interact("formula")
				chk(true, "client requested the pickup from the host")
				step = 4
				t = 0.0
		4:
			var used_now: bool = main.game.interactables["formula"].used
			if main.game.phase == "COLLECT" and used_now:
				chk(true, "client received the state snapshot: phase COLLECT")
				chk(true, "client hid the taken formula item (taken event)")
				_finish()
			elif t > 12.0:
				chk(main.game.phase == "COLLECT", "client phase became COLLECT (was %s)" % main.game.phase)
				chk(used_now, "client hid the taken formula item (used=%s)" % str(used_now))
				_finish()
