extends StaticBody3D
## An interactable object: pickups (detailed GLB resting on the floor + soft glow ring)
## and consoles (GLB pedestal). Falls back to a primitive box when a model is missing.

var id := ""
var label := ""
var enabled := true
var used := false
var bobbing := false
var _t := 0.0
var _spin := 0.0
var _base_y := 0.0
var mesh: MeshInstance3D
var model: Node3D = null
var ring: MeshInstance3D = null
var collider_y := 0.5
var has_model := false

func setup(id_: String, label_: String, size: Vector3, color: Color, pos: Vector3, bob: bool = false, emis: float = 0.0) -> void:
	# legacy primitive box setup
	id = id_
	label = label_
	bobbing = bob
	position = pos
	_base_y = pos.y
	collider_y = size.y * 0.5
	collision_layer = 2
	collision_mask = 0
	add_to_group("interactable")

	mesh = MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = size
	mesh.mesh = bm
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.roughness = 0.8
	if bob:
		m.emission_enabled = true
		m.emission = color
		m.emission_energy_multiplier = 0.8
	elif emis > 0.0:
		m.emission_enabled = true
		m.emission = color
		m.emission_energy_multiplier = emis
	mesh.material_override = m
	add_child(mesh)

	var cs := CollisionShape3D.new()
	var sh := BoxShape3D.new()
	sh.size = size
	cs.shape = sh
	add_child(cs)

func setup_model(id_: String, label_: String, model_path: String, mscale: float, pos: Vector3,
		bob: bool, glow: Color, csize: Vector3, cy: float) -> void:
	id = id_
	label = label_
	bobbing = bob
	position = pos
	_base_y = pos.y
	collider_y = cy
	collision_layer = 2
	collision_mask = 0
	add_to_group("interactable")

	model = Cfg.spawn_prop(model_path, self, Vector3.ZERO, 0.0, mscale)
	if model != null:
		has_model = true
		if id_.begins_with("secret"):
			_apply_gold_flake(model)
	else:
		mesh = MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = csize
		mesh.mesh = bm
		var m := StandardMaterial3D.new()
		m.albedo_color = glow
		m.roughness = 0.7
		mesh.material_override = m
		mesh.position = Vector3(0, cy, 0)
		add_child(mesh)

	if bob:
		_add_glow_ring(glow, max(csize.x, csize.z) * 0.85)

	var cs := CollisionShape3D.new()
	var sh := BoxShape3D.new()
	sh.size = csize
	cs.shape = sh
	cs.position = Vector3(0, cy, 0)
	add_child(cs)

func add_pedestal(h: float, w: float, col: Color) -> void:
	# steel plinth for display items (bell) — sits under the GLB, extends the collider
	var pm := Cfg.box(self, Vector3(w, h, w), Vector3(0, h * 0.5, 0), col)
	pm.material_override = Cfg.mat(col, 0.45)
	pm.set_meta("metal", true)
	if model != null:
		model.position.y = h
	collider_y = h + 0.15
	for c in get_children():
		if c is CollisionShape3D:
			var sh: BoxShape3D = (c as CollisionShape3D).shape
			sh.size = Vector3(w, h + 0.35, w)
			(c as CollisionShape3D).position = Vector3(0, (h + 0.35) * 0.5, 0)

func _apply_gold_flake(node: Node) -> void:
	# v12: swap the golden-scoop materials for a clearcoat gold flake shader
	var sh: Shader = load("res://shaders/gold_flake.gdshader")
	if sh == null:
		return
	var gm := ShaderMaterial.new()
	gm.shader = sh
	for c in node.find_children("*", "MeshInstance3D", true, false):
		(c as MeshInstance3D).material_override = gm

func _add_glow_ring(col: Color, r: float) -> void:
	ring = MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = r
	cm.bottom_radius = r
	cm.height = 0.012
	ring.mesh = cm
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = Color(col.r, col.g, col.b, 0.20)
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.emission_enabled = true
	m.emission = col
	m.emission_energy_multiplier = 0.35
	ring.material_override = m
	ring.position = Vector3(0, 0.014, 0)
	add_child(ring)
	var l := OmniLight3D.new()
	l.light_color = col
	l.light_energy = 0.45
	l.omni_range = 1.9
	l.omni_attenuation = 1.4
	l.light_specular = 0.4
	l.position = Vector3(0, 0.34, 0)
	add_child(l)

func _process(delta: float) -> void:
	if not bobbing or used:
		return
	_t += delta
	_spin += delta * 0.55
	rotation.y = _spin
	position.y = _base_y + sin(_t * 1.9) * 0.015
	if ring != null:
		ring.position.y = 0.014 - (position.y - _base_y)

func disable() -> void:
	used = true
	visible = false
	collision_layer = 0
