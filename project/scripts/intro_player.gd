extends CanvasLayer
## v15: story intro cutscene (Ogg Theora). Skippable with ENTER / ESC / SPACE / mouse click.

signal finished
var _player: VideoStreamPlayer
var _hint: Label
var _done := false

func _ready() -> void:
	layer = 70
	process_mode = Node.PROCESS_MODE_ALWAYS
	var bg := ColorRect.new()
	bg.color = Color(0, 0, 0, 1)
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(bg)
	_player = VideoStreamPlayer.new()
	_player.set_anchors_preset(Control.PRESET_FULL_RECT)
	_player.expand = true
	_player.volume_db = 0.0
	if ResourceLoader.exists("res://assets/intro/intro_story.ogv"):
		_player.stream = load("res://assets/intro/intro_story.ogv")
	add_child(_player)
	_player.finished.connect(_finish)
	_hint = Label.new()
	_hint.text = "ENTER / ESC — skip intro"
	_hint.position = Vector2(980, 684)
	_hint.add_theme_font_size_override("font_size", 15)
	_hint.add_theme_color_override("font_color", Color(0.72, 0.74, 0.8))
	add_child(_hint)
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	if _player.stream != null:
		_player.play()
	else:
		_finish.call_deferred()

func _unhandled_input(event: InputEvent) -> void:
	if _done:
		return
	if event is InputEventKey and event.pressed and not event.echo:
		if event.physical_keycode == KEY_ENTER or event.physical_keycode == KEY_KP_ENTER or event.physical_keycode == KEY_ESCAPE or event.physical_keycode == KEY_SPACE:
			_finish()
			get_viewport().set_input_as_handled()
	elif event is InputEventMouseButton and event.pressed:
		_finish()
		get_viewport().set_input_as_handled()

func _finish() -> void:
	if _done:
		return
	_done = true
	if _player != null:
		_player.stop()
	finished.emit()
