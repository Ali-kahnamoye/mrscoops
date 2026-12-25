extends SceneTree
## Headless probe: inspect imported GLB assets (animations, skeleton, size).

func _init() -> void:
	var names := ["volt", "cryo", "echo", "cocoa", "scoops", "vending_machine", "crate", "barrel", "cone_sign", "lamp_fixture"]
	for nm in names:
		var path := "res://assets/models/%s.glb" % nm
		if not ResourceLoader.exists(path):
			print("[probe] MISSING ", path)
			continue
		var ps: PackedScene = load(path)
		var n: Node3D = ps.instantiate()
		var aps := n.find_children("*", "AnimationPlayer", true, false)
		var skels := n.find_children("*", "Skeleton3D", true, false)
		var meshes := n.find_children("*", "MeshInstance3D", true, false)
		print("[probe] %s  root=%s  meshes=%d  skels=%d  animplayers=%d" % [nm, n.name, meshes.size(), skels.size(), aps.size()])
		if skels.size() > 0:
			var sk: Skeleton3D = skels[0]
			var bones: Array = []
			for i in sk.get_bone_count():
				bones.append(sk.get_bone_name(i))
			print("        bones(%d): %s" % [sk.get_bone_count(), ", ".join(bones)])
		for ap in aps:
			var names2 := ap.get_animation_list()
			var info: Array = []
			for a in names2:
				var an: Animation = ap.get_animation(a)
				info.append("%s(%.2fs,loop=%d)" % [a, an.length, int(an.loop_mode)])
			print("        anims: ", " ".join(info))
		n.free()
	quit()
