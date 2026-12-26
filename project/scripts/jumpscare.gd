extends CanvasLayer
## v19: Mr. Scoops jump scare — slams a huge face on screen with shake, zoom and a screech.
signal done
var t := 0.0
var dur := 0.95
var img: TextureRect
var flash: ColorRect

func _ready() -> void:
	layer = 90
	process_mode = Node.PROCESS_MODE_ALWAYS
	var bg := ColorRect.new()
	bg.color = Color(0.05, 0.0, 0.0, 0.97)
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(bg)
	img = TextureRect.new()
	var tp := "res://assets/sprites/scoops_front.png"
	if ResourceLoader.exists(tp):
		img.texture = load(tp)
	img.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	img.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	img.position = Vector2(0, 0)
	img.size = Vector2(1280, 720)
	img.pivot_offset = Vector2(640, 360)
	add_child(img)
	flash = ColorRect.new()
	flash.color = Color(1, 1, 1, 0.9)
	flash.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(flash)

func _process(delta: float) -> void:
	t += delta
	var u: float = clampf(t / dur, 0.0, 1.0)
	var sc: float = lerpf(0.66, 1.32, pow(u, 0.45))
	img.scale = Vector2(sc, sc)
	var amp: float = 30.0 * (1.0 - u * 0.55)
	img.position = Vector2(640 - 640 * sc + randf_range(-amp, amp), 360 - 360 * sc + randf_range(-amp * 0.8, amp * 0.8))
	img.rotation = randf_range(-0.035, 0.035) * (1.0 - u * 0.5)
	img.modulate = Color(1.0, lerpf(1.0, 0.80, u), lerpf(1.0, 0.74, u))
	flash.color = Color(1, 1, 1, maxf(0.0, 0.9 - t * 7.0))
	if u >= 1.0:
		done.emit()
		queue_free()
