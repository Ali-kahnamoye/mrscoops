extends CanvasLayer
## In-game HUD: objectives, stats, prompts, messages, downed/dead overlays.

var objective_label: Label
var stats_label: Label
var prompt_label: Label
var msg_label: Label
var ability_label: Label
var radar_label: Label
var vitals_label: Label
var crosshair: ColorRect
var down_layer: ColorRect
var down_label: Label
var dead_layer: ColorRect
var dead_label: Label

var msg_timer := 0.0

func _ready() -> void:
	layer = 5

	crosshair = ColorRect.new()
	crosshair.color = Color(1, 1, 1, 0.85)
	crosshair.position = Vector2(638, 358)
	crosshair.size = Vector2(4, 4)
	crosshair.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(crosshair)

	_panel(Rect2(12, 8, 600, 186), 0.52)
	_panel(Rect2(850, 8, 418, 116), 0.52)
	_panel(Rect2(12, 668, 560, 42), 0.42)
	_panel(Rect2(848, 668, 420, 42), 0.42)
	objective_label = _mk_label("", Vector2(24, 16), Vector2(560, 220), 17, Color(0.92, 0.94, 0.98))
	stats_label = _mk_label("", Vector2(860, 16), Vector2(396, 120), 17, Color(0.92, 0.94, 0.98), HORIZONTAL_ALIGNMENT_RIGHT)
	prompt_label = _mk_label("", Vector2(240, 392), Vector2(800, 34), 22, Color(1.0, 0.92, 0.6), HORIZONTAL_ALIGNMENT_CENTER)
	msg_label = _mk_label("", Vector2(140, 556), Vector2(1000, 40), 20, Color(1.0, 0.85, 0.45), HORIZONTAL_ALIGNMENT_CENTER)
	ability_label = _mk_label("", Vector2(24, 676), Vector2(700, 30), 16, Color(0.75, 0.9, 1.0))
	radar_label = _mk_label("", Vector2(340, 60), Vector2(600, 30), 18, Color(0.6, 1.0, 0.95), HORIZONTAL_ALIGNMENT_CENTER)
	vitals_label = _mk_label("", Vector2(860, 676), Vector2(396, 30), 16, Color(1.0, 0.8, 0.8), HORIZONTAL_ALIGNMENT_RIGHT)

	down_layer = ColorRect.new()
	down_layer.color = Color(0.55, 0.02, 0.02, 0.38)
	down_layer.position = Vector2.ZERO
	down_layer.size = Vector2(1280, 720)
	down_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	down_layer.visible = false
	add_child(down_layer)

	down_label = _mk_label("", Vector2(140, 300), Vector2(1000, 100), 30, Color(1, 0.9, 0.9), HORIZONTAL_ALIGNMENT_CENTER)

	dead_layer = ColorRect.new()
	dead_layer.color = Color(0, 0, 0, 0.78)
	dead_layer.position = Vector2.ZERO
	dead_layer.size = Vector2(1280, 720)
	dead_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	dead_layer.visible = false
	add_child(dead_layer)

	dead_label = _mk_label("", Vector2(140, 250), Vector2(1000, 200), 40, Color(1, 0.35, 0.35), HORIZONTAL_ALIGNMENT_CENTER)

func _panel(r: Rect2, alpha: float) -> Panel:
	var pn := Panel.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.02, 0.025, 0.04, alpha)
	sb.border_color = Color(0.85, 0.75, 0.55, 0.22)
	sb.set_border_width_all(1)
	sb.border_width_left = 3
	sb.border_color = Color(0.95, 0.70, 0.30, 0.55)
	sb.set_corner_radius_all(6)
	sb.shadow_color = Color(0, 0, 0, 0.25)
	sb.shadow_size = 6
	pn.add_theme_stylebox_override("panel", sb)
	pn.position = r.position
	pn.size = r.size
	pn.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(pn)
	return pn

func _mk_label(text: String, pos: Vector2, size: Vector2, fsize: int, col: Color, align: int = HORIZONTAL_ALIGNMENT_LEFT) -> Label:
	var l := Label.new()
	l.text = text
	l.position = pos
	l.size = size
	l.horizontal_alignment = align
	l.add_theme_font_size_override("font_size", fsize)
	l.add_theme_color_override("font_color", col)
	l.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.9))
	l.add_theme_constant_override("outline_size", 5)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(l)
	return l

func set_objectives(lines: Array) -> void:
	var txt := "OBJECTIVES\n"
	for s in lines:
		txt += str(s) + "\n"
	objective_label.text = txt

func set_stats(t: String) -> void:
	stats_label.text = t

func set_prompt(t: String) -> void:
	prompt_label.text = t

func set_ability(t: String) -> void:
	ability_label.text = t

func set_radar(t: String) -> void:
	radar_label.text = t

func set_vitals(t: String) -> void:
	vitals_label.text = t

func message(t: String, secs: float = 2.5) -> void:
	msg_label.text = t
	msg_timer = secs

func show_downed(t: String) -> void:
	down_layer.visible = true
	down_label.text = t

func hide_downed() -> void:
	down_layer.visible = false
	down_label.text = ""

func show_dead() -> void:
	dead_layer.visible = true
	dead_label.text = "YOU WERE SERVED\n\nPress R to try again"
	down_layer.visible = false

func hide_dead() -> void:
	dead_layer.visible = false

func _process(delta: float) -> void:
	if msg_timer > 0.0:
		msg_timer -= delta
		if msg_timer <= 0.0:
			msg_label.text = ""
