extends SceneTree
func _init():
	var ps = load("res://assets/models/volt.glb")
	var n = ps.instantiate()
	_dump(n, 0)
	print("AABB?")
	var ap = n.find_child("AnimationPlayer", true, false)
	if ap:
		print("AP ", ap.name, " root=", ap.root_node, " anims=", ap.get_animation_list())
		for a in ap.get_animation_list():
			var an = ap.get_animation(a)
			print("  ", a, " len=", an.length, " loop=", an.loop_mode, " tracks=", an.get_track_count(), " path0=", an.track_get_path(0) if an.get_track_count() > 0 else "")
	quit()
func _dump(n, d):
	print("  ".repeat(d), n.name, " [", n.get_class(), "]")
	for c in n.get_children():
		_dump(c, d + 1)
