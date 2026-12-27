extends Node
## Global configuration, palette, helpers, character definitions.

const CELL := 2.5
const WALL_H := 3.6

# ---- Palette ----
const C_VANILLA := Color(0.96, 0.90, 0.76)
const C_CHOCOLATE := Color(0.33, 0.19, 0.11)
const C_STRAWBERRY := Color(0.93, 0.50, 0.60)
const C_WAFER := Color(0.80, 0.62, 0.38)
const C_CHERRY := Color(0.78, 0.07, 0.12)
const C_CREAM := Color(0.99, 0.97, 0.92)
const C_BRAND_RED := Color(0.88, 0.22, 0.27)
const C_BRAND_MINT := Color(0.50, 0.85, 0.78)
const C_WALL := Color(0.42, 0.47, 0.47)
const C_FLOOR := Color(0.12, 0.13, 0.16)
const C_DARK := Color(0.03, 0.03, 0.04)
const C_GOLD := Color(1.0, 0.85, 0.45)
# pastel scoop palette (reference concept: mint, lavender, sky, butter, pink)
const C_MINT := Color(0.64, 0.90, 0.76)
const C_LAVENDER := Color(0.77, 0.69, 0.90)
const C_SKY := Color(0.68, 0.87, 0.97)
const C_BUTTER := Color(1.0, 0.95, 0.70)
const C_PINK := Color(0.97, 0.66, 0.76)
const C_SYRUP := Color(0.20, 0.10, 0.05)

const CHARACTERS := [
	{"id": "volt", "name": "Volt-Tech", "flavor": "Tech", "ability": "Decoy Clone",
	 "desc": "Q: spawns a decoy clone of you — Mr. Scoops chases whoever is closer, you or the clone. Cooldown 18s.", "cooldown": 18.0,
	 "color": Color(1.0, 0.55, 0.15)},
	{"id": "cryo", "name": "Cryo-Seer", "flavor": "Supernatural", "ability": "Spirit Blade",
	 "desc": "Q: summons a magic sword — one strike (LMB) stuns Mr. Scoops 5s and cancels HUNTER MODE. Reach 3.4 m = 2x his arm. Cooldown 20s.", "cooldown": 20.0,
	 "color": Color(0.55, 0.80, 0.95)},
	{"id": "echo", "name": "Echo-Scout", "flavor": "Sound", "ability": "Ghost Veil",
	 "desc": "Q: invisible for 7s — he cannot see you even from the front; only a direct touch lets him hit you. Cooldown 22s.", "cooldown": 22.0,
	 "color": Color(0.72, 0.68, 0.5)},
	{"id": "cocoa", "name": "Cocoa-Medic", "flavor": "Support", "ability": "Alarm Clock",
	 "desc": "Q: throws an alarm clock — 2s later it rings and pulls Mr. Scoops to that spot. Cooldown 16s.", "cooldown": 16.0,
	 "color": Color(0.85, 0.45, 0.4)},
]

var shots_dir := ""
var selftest := false
var perf := false
var prop_count := 0

var _pbr_cache := {}


func pbr(albedo: Color, rough: float = 0.7, metallic: float = 0.0, normal_scale: float = 0.8, emission: float = 0.0) -> StandardMaterial3D:
	# v24: one material language - albedo variation (ramped noise) + roughness map + normal map, cached per parameter set
	var key := "%s|%.2f|%.2f|%.2f|%.2f" % [albedo.to_html(false), rough, metallic, normal_scale, emission]
	if _pbr_cache.has(key):
		return _pbr_cache[key]
	var m := StandardMaterial3D.new()
	var seed_i := int(absf(albedo.r * 91.0 + albedo.g * 57.0 + albedo.b * 33.0) * 100.0) % 9973
	if emission > 0.0:
		m.albedo_color = albedo
		m.roughness = rough
		m.emission_enabled = true
		m.emission = albedo
		m.emission_energy_multiplier = emission
		_pbr_cache[key] = m
		return m
	m.albedo_color = Color(minf(1.0, albedo.r * 1.10), minf(1.0, albedo.g * 1.10), minf(1.0, albedo.b * 1.10))
	m.roughness = clampf(rough * 1.35, 0.15, 1.0)
	m.metallic = clampf(metallic, 0.0, 1.0)
	m.metallic_specular = 0.55 if metallic > 0.4 else 0.42
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	# albedo variation: seamless noise mapped to 0.82..1.0 so the base colour stays readable
	var nz := FastNoiseLite.new()
	nz.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	nz.seed = seed_i
	nz.frequency = 0.045
	var at := NoiseTexture2D.new()
	at.width = 256
	at.height = 256
	at.seamless = true
	at.noise = nz
	var gr := Gradient.new()
	gr.set_color(0, Color(0.80, 0.80, 0.80, 1.0))
	gr.set_color(1, Color(1.0, 1.0, 1.0, 1.0))
	at.color_ramp = gr
	m.albedo_texture = at
	m.uv1_scale = Vector3(0.35, 0.35, 0.35)
	# roughness map (never a single constant): noise 0.45..1.0 multiplied by the base roughness above
	var nz2 := FastNoiseLite.new()
	nz2.noise_type = FastNoiseLite.TYPE_SIMPLEX
	nz2.seed = seed_i + 17
	nz2.frequency = 0.09
	var rt := NoiseTexture2D.new()
	rt.width = 256
	rt.height = 256
	rt.seamless = true
	rt.noise = nz2
	var gr2 := Gradient.new()
	gr2.set_color(0, Color(0.45, 0.45, 0.45, 1.0))
	gr2.set_color(1, Color(1.0, 1.0, 1.0, 1.0))
	rt.color_ramp = gr2
	m.roughness_texture = rt
	m.roughness_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_RED
	# normal map from noise (as_normal_map) for surface tooth
	if normal_scale > 0.0:
		var nz3 := FastNoiseLite.new()
		nz3.noise_type = FastNoiseLite.TYPE_SIMPLEX
		nz3.seed = seed_i + 41
		nz3.frequency = 0.07
		var nt := NoiseTexture2D.new()
		nt.width = 256
		nt.height = 256
		nt.seamless = true
		nt.noise = nz3
		nt.as_normal_map = true
		nt.bump_strength = normal_scale * 6.0
		m.normal_enabled = true
		m.normal_texture = nt
		m.normal_scale = normal_scale
	_pbr_cache[key] = m
	return m


func mat(color: Color, rough: float = 0.85, emission: float = 0.0) -> StandardMaterial3D:
	# v24: every flat colour prop now goes through the PBR helper (emission materials stay simple)
	if emission > 0.0:
		return pbr(color, rough, 0.0, 0.0, emission)
	return pbr(color, rough, 0.0, 0.8, 0.0)

func mesh_node(parent: Node, mesh: Mesh, pos: Vector3, color: Color, emission: float = 0.0) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = mat(color, 0.85, emission)
	mi.position = pos
	parent.add_child(mi)
	return mi

func box(parent: Node, size: Vector3, pos: Vector3, color: Color, collide: bool = false, emission: float = 0.0) -> MeshInstance3D:
	var bm := BoxMesh.new()
	bm.size = size
	var mi := mesh_node(parent, bm, pos, color, emission)
	if collide:
		add_box_collider(parent, size, pos)
	return mi

func add_box_collider(parent: Node, size: Vector3, pos: Vector3) -> StaticBody3D:
	var sb := StaticBody3D.new()
	sb.position = pos
	var cs := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = size
	cs.shape = shape
	sb.add_child(cs)
	parent.add_child(sb)
	return sb

func sphere(parent: Node, radius: float, pos: Vector3, color: Color, emission: float = 0.0) -> MeshInstance3D:
	var sm := SphereMesh.new()
	sm.radius = radius
	sm.height = radius * 2.0
	return mesh_node(parent, sm, pos, color, emission)

func cyl(parent: Node, top_r: float, bot_r: float, height: float, pos: Vector3, color: Color, emission: float = 0.0) -> MeshInstance3D:
	var cm := CylinderMesh.new()
	cm.top_radius = top_r
	cm.bottom_radius = bot_r
	cm.height = height
	return mesh_node(parent, cm, pos, color, emission)

func omni(parent: Node, pos: Vector3, color: Color, energy: float = 1.2, rng: float = 12.0) -> OmniLight3D:
	var l := OmniLight3D.new()
	l.position = pos
	l.light_color = color
	l.light_energy = energy
	l.omni_range = rng
	parent.add_child(l)
	return l

func snap(shot_name: String) -> void:
	if shots_dir == "":
		return
	await RenderingServer.frame_post_draw
	var img: Image = get_viewport().get_texture().get_image()
	img.save_png(shots_dir.path_join(shot_name + ".png"))
	print("[shot] ", shot_name)

# ---------------- procedural audio ----------------

var _sfx := {}

func wav(freq: float, dur: float, vol: float = 0.5, sweep_to: float = -1.0, noise_mix: float = 0.0, looped: bool = false) -> AudioStreamWAV:
	var rate := 22050
	var n := int(rate * dur)
	var data := PackedByteArray()
	data.resize(n * 2)
	var phase := 0.0
	for i in n:
		var t := float(i) / rate
		var f := freq
		if sweep_to > 0.0:
			f = lerpf(freq, sweep_to, t / dur)
		phase += TAU * f / rate
		var s := sin(phase) * (1.0 - t / dur * (0.0 if looped else 1.0))
		if noise_mix > 0.0:
			s = s * (1.0 - noise_mix) + randf_range(-1.0, 1.0) * noise_mix
		var v := int(clamp(s * vol, -1.0, 1.0) * 32767.0)
		data.encode_s16(i * 2, v)
	var w := AudioStreamWAV.new()
	w.format = AudioStreamWAV.FORMAT_16_BITS
	w.mix_rate = rate
	w.stereo = false
	w.data = data
	if looped:
		w.loop_mode = AudioStreamWAV.LOOP_FORWARD
		w.loop_begin = 0
		w.loop_end = n
	return w

func sfx(sname: String) -> AudioStreamWAV:
	if _sfx.has(sname):
		return _sfx[sname]
	var w: AudioStreamWAV
	match sname:
		"pickup":
			w = wav(880.0, 0.12, 0.5)
		"bell":
			w = wav(1320.0, 0.7, 0.5)
		"alarm":
			w = wav(600.0, 0.9, 0.45, 1100.0)
		"hit":
			w = wav(120.0, 0.25, 0.6, 60.0)
		"revive":
			w = wav(440.0, 0.4, 0.5, 880.0)
		"beep":
			w = wav(660.0, 0.1, 0.4)
		"hum":
			w = wav(55.0, 1.0, 0.4, -1.0, 0.05, true)
		_:
			w = wav(440.0, 0.1, 0.4)
	_sfx[sname] = w
	return w


# ---------------- GLB model helpers (v9, Blender-authored models) ----------------

func scene_aabb(root: Node3D) -> AABB:
	var out := AABB()
	var first := true
	var list: Array = root.find_children("*", "MeshInstance3D", true, false)
	if root is MeshInstance3D:
		list.append(root)
	for mi in list:
		var m: MeshInstance3D = mi
		var ab: AABB = m.get_aabb()
		var t := Transform3D.IDENTITY
		var cur: Node = m
		while cur != null and cur != root:
			if cur is Node3D:
				t = (cur as Node3D).transform * t
			cur = cur.get_parent()
		ab = t * ab
		if first:
			out = ab
			first = false
		else:
			out = out.merge(ab)
	return out

func spawn_prop(path: String, parent: Node3D, pos: Vector3, rot_y: float = 0.0, sc: float = 1.0) -> Node3D:
	# instantiates a Blender GLB at its natural metre scale (1 Blender unit = 1 m), origin at base
	if not ResourceLoader.exists(path):
		return null
	var ps = load(path)
	if ps == null:
		return null
	var node: Node3D = ps.instantiate()
	parent.add_child(node)
	node.position = pos
	node.rotation.y = rot_y
	prop_count += 1
	if sc != 1.0:
		node.scale = Vector3(sc, sc, sc)
	return node

func find_anim_player(root: Node) -> AnimationPlayer:
	if root == null:
		return null
	var arr: Array = root.find_children("*", "AnimationPlayer", true, false)
	if arr.size() > 0:
		return arr[0]
	return null

func spawn_model(path: String, parent: Node3D, target_h: float, face_plus_z: bool = false) -> Node3D:
	# instantiates a glb whose front is -Z (Blender +Y), scaled to target_h and set on the floor
	if not ResourceLoader.exists(path):
		return null
	var ps = load(path)
	if ps == null:
		return null
	var node: Node3D = ps.instantiate()
	parent.add_child(node)
	var ab := scene_aabb(node)
	if ab.size.y > 0.01:
		var sc: float = target_h / ab.size.y
		node.scale = Vector3(sc, sc, sc)
		node.position = Vector3(0, -ab.position.y * sc, 0)
	if face_plus_z:
		node.rotation.y = PI
	return node
