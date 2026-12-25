extends Node
## v15 intro video test: plays the intro cutscene, checks that the stream is running, snapshots a frame.
var main = null
var intro = null
var t := 0.0
var step := 0

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS

func _process(delta: float) -> void:
	t += delta
	if step == 0 and t > 0.8:
		intro = load("res://scripts/intro_player.gd").new()
		main.add_child(intro)
		step = 1
	elif step == 1 and t > 3.6:
		step = 2
		var pl: VideoStreamPlayer = intro._player
		var playing: bool = pl != null and pl.is_playing()
		var sl: float = pl.get_stream_length() if pl != null else -1.0
		var pos: float = pl.stream_position if pl != null else -1.0
		print("[introtest] playing=", playing, " pos=", snappedf(pos, 0.01), " length=", snappedf(sl, 0.01))
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png(OS.get_user_data_dir() + "/intro_frame.png")
		print("[introtest] SNAP ", OS.get_user_data_dir() + "/intro_frame.png")
		var ok: bool = playing and sl > 30.0 and pos > 1.0
		print("[introtest] === RESULT: ", "OK" if ok else "FAILED", " ===")
		get_tree().quit(0 if ok else 1)
