extends RefCounted
## Factory map: grid data, zone names, BFS pathfinding, 3D builder.

const GW := 36
const GH := 26

const ROOMS := [
	{"n": "SAFE ROOM", "x0": 4, "z0": 10, "x1": 7, "z1": 12},
	{"n": "CORRIDOR", "x0": 8, "z0": 11, "x1": 9, "z1": 11},
	{"n": "CORRIDOR", "x0": 11, "z0": 7, "x1": 12, "z1": 7},
	{"n": "OFFICE", "x0": 9, "z0": 2, "x1": 14, "z1": 6},
	{"n": "CORRIDOR", "x0": 22, "z0": 10, "x1": 24, "z1": 11},
	{"n": "CORRIDOR", "x0": 15, "z0": 16, "x1": 16, "z1": 16},
	{"n": "CORRIDOR", "x0": 23, "z0": 14, "x1": 24, "z1": 16},
	{"n": "MIXING BAY", "x0": 12, "z0": 8, "x1": 17, "z1": 9},
	{"n": "CATWALK", "x0": 18, "z0": 8, "x1": 20, "z1": 9},
	{"n": "QC LAB", "x0": 18, "z0": 14, "x1": 20, "z1": 15},
	{"n": "BRANDED TUB STACKS", "x0": 10, "z0": 13, "x1": 11, "z1": 14},
	{"n": "STAFF ENTRY", "x0": 10, "z0": 15, "x1": 11, "z1": 15},
	{"n": "FILLING HALL", "x0": 10, "z0": 8, "x1": 21, "z1": 15},
	{"n": "BLAST CELL", "x0": 30, "z0": 9, "x1": 33, "z1": 10},
	{"n": "COLD LOCKERS", "x0": 25, "z0": 13, "x1": 27, "z1": 14},
	{"n": "MASCOT ROW", "x0": 25, "z0": 10, "x1": 29, "z1": 12},
	{"n": "FREEZER", "x0": 25, "z0": 9, "x1": 33, "z1": 14},
	{"n": "BOILER", "x0": 21, "z0": 17, "x1": 23, "z1": 19},
	{"n": "MASCOT ARCHIVE", "x0": 14, "z0": 21, "x1": 17, "z1": 23},
	{"n": "RECIPE ROOM", "x0": 19, "z0": 21, "x1": 23, "z1": 23},
	{"n": "BASEMENT", "x0": 14, "z0": 17, "x1": 23, "z1": 23},
]

# v13: per-room ceiling heights (absolute Y) and raised floor levels
const ROOM_H := {"FILLING HALL": 9.0, "MIXING BAY": 8.2, "CATWALK": 7.0, "QC LAB": 4.6, "BRANDED TUB STACKS": 5.4, "STAFF ENTRY": 4.2, "OFFICE": 4.8, "FREEZER": 7.0, "BLAST CELL": 5.8, "COLD LOCKERS": 4.4, "MASCOT ROW": 6.4, "BASEMENT": 5.8, "BOILER": 5.0, "MASCOT ARCHIVE": 5.4, "RECIPE ROOM": 4.8, "SAFE ROOM": 3.9}
const ROOM_FLOOR := {"OFFICE": 0.8}

const LIGHTS := [
	[12, 12, Color(1.00, 0.86, 0.62), 1.05, 16.0],
	[16, 12, Color(1.00, 0.86, 0.62), 1.05, 16.0],
	[20, 12, Color(1.00, 0.86, 0.62), 1.05, 16.0],
	[13, 15, Color(1.00, 0.86, 0.62), 1.05, 16.0],
	[17, 15, Color(1.00, 0.86, 0.62), 1.05, 16.0],
	[15, 10, Color(1.00, 0.86, 0.62), 1.05, 16.0],
	[20, 10, Color(1.00, 0.86, 0.62), 1.05, 16.0],
	[14, 9, Color(1.00, 0.72, 0.45), 0.90, 13.0],
	[19, 9, Color(1.00, 0.86, 0.62), 0.85, 11.0],
	[19, 14, Color(0.85, 0.96, 0.90), 0.85, 10.0],
	[11, 15, Color(1.00, 0.86, 0.62), 0.75, 10.0],
	[11, 7, Color(0.78, 0.86, 1.00), 0.70, 10.0],
	[12, 7, Color(0.78, 0.86, 1.00), 0.70, 10.0],
	[10, 3, Color(0.92, 0.96, 0.80), 0.85, 11.0],
	[13, 3, Color(0.92, 0.96, 0.80), 0.85, 11.0],
	[10, 5, Color(0.92, 0.96, 0.80), 0.85, 11.0],
	[13, 5, Color(0.92, 0.96, 0.80), 0.85, 11.0],
	[22, 10, Color(0.78, 0.86, 1.00), 0.60, 9.0],
	[24, 11, Color(0.78, 0.86, 1.00), 0.60, 9.0],
	[26, 10, Color(0.62, 0.86, 1.00), 1.00, 15.0],
	[28, 10, Color(0.62, 0.86, 1.00), 1.00, 15.0],
	[26, 12, Color(0.62, 0.86, 1.00), 1.00, 15.0],
	[28, 12, Color(0.62, 0.86, 1.00), 1.00, 15.0],
	[31, 11, Color(0.62, 0.86, 1.00), 1.00, 15.0],
	[31, 13, Color(0.62, 0.86, 1.00), 1.00, 15.0],
	[29, 14, Color(0.62, 0.86, 1.00), 1.00, 15.0],
	[32, 9, Color(0.50, 0.80, 1.00), 0.90, 12.0],
	[25, 13, Color(0.60, 0.80, 1.00), 0.70, 9.0],
	[23, 15, Color(0.60, 0.78, 1.00), 0.55, 9.0],
	[15, 16, Color(0.78, 0.86, 1.00), 0.55, 9.0],
	[16, 16, Color(0.78, 0.86, 1.00), 0.55, 9.0],
	[16, 18, Color(1.00, 0.66, 0.34), 0.85, 14.0],
	[18, 20, Color(1.00, 0.66, 0.34), 0.85, 14.0],
	[15, 20, Color(1.00, 0.66, 0.34), 0.85, 14.0],
	[22, 18, Color(1.00, 0.55, 0.30), 0.90, 12.0],
	[15, 22, Color(1.00, 0.78, 0.50), 0.70, 11.0],
	[21, 22, Color(0.50, 0.92, 0.85), 0.85, 12.0],
	[5, 10, Color(1.00, 0.90, 0.74), 1.30, 13.0],
	[7, 12, Color(0.78, 0.86, 1.00), 1.00, 11.0],
]

# decorative / colliding prop boxes: [cx, cz, size_x, size_y, size_z, color, collide]
const PROPS := [
	[13, 8, 2.2, 3.0, 2.2, Color(0.50, 0.53, 0.58), true],
	[16, 9, 2.0, 2.6, 2.0, Color(0.50, 0.53, 0.58), true],
	[16, 11, 8.5, 0.95, 0.9, Color(0.36, 0.38, 0.42), true],
	[16, 13, 8.5, 0.95, 0.9, Color(0.36, 0.38, 0.42), true],
	[11, 12, 2.0, 0.85, 1.3, Color(0.50, 0.45, 0.40), true],
	[10, 13, 1.7, 1.5, 1.7, Color(0.55, 0.50, 0.42), true],
	[11, 14, 1.5, 1.1, 1.5, Color(0.55, 0.50, 0.42), true],
	[30, 11, 1.8, 2.2, 2.0, Color(0.60, 0.70, 0.76), true],
	[31, 12, 2.2, 2.6, 2.0, Color(0.30, 0.34, 0.40), true],
	[22, 18, 2.4, 3.4, 2.4, Color(0.32, 0.24, 0.18), true],
	[21, 22, 2.2, 2.8, 2.2, Color(0.40, 0.42, 0.44), true],
	[16, 19, 1.6, 1.3, 1.6, Color(0.30, 0.30, 0.32), true],
	[18, 18, 1.3, 1.0, 1.3, Color(0.28, 0.28, 0.30), true],
	[12, 3, 1.7, 0.78, 0.85, Color(0.45, 0.36, 0.26), true],
	[10, 5, 1.6, 0.78, 0.85, Color(0.45, 0.36, 0.26), true],
]

var grid: Array = []
var puddle_pos: Array = []
var _floor_mat: ShaderMaterial = null
var _ceil_mat: ShaderMaterial = null
var _wall_mats := {}
var flicker_lights: Array = []
var all_lights: Array = []
var shadow_lights: Array = []
var vol_lights: Array = []
var moonlight: DirectionalLight3D = null
var mist_volumes: Array = []
var _puddle_mats: Dictionary = {}
var _shadow_budget := 10

const FLOOR_SHADER := preload("res://shaders/floor.gdshader")
const WALL_SHADER := preload("res://shaders/wall.gdshader")
const CEILING_SHADER := preload("res://shaders/ceiling.gdshader")

# per-zone wall identity: [paint colour, grime colour]
const WALL_STYLES := {
	"default": [Color(0.40, 0.45, 0.44), Color(0.15, 0.15, 0.14)],
	"LOBBY": [Color(0.44, 0.41, 0.37), Color(0.15, 0.14, 0.13)],
	"COOLER": [Color(0.34, 0.46, 0.56), Color(0.10, 0.13, 0.17)],
	"FILLING HALL": [Color(0.47, 0.39, 0.29), Color(0.17, 0.13, 0.09)],
	"MIXING BAY": [Color(0.44, 0.40, 0.33), Color(0.16, 0.14, 0.11)],
	"CATWALK": [Color(0.42, 0.40, 0.36), Color(0.15, 0.14, 0.12)],
	"QC LAB": [Color(0.52, 0.56, 0.52), Color(0.18, 0.20, 0.18)],
	"BRANDED TUB STACKS": [Color(0.50, 0.40, 0.34), Color(0.18, 0.13, 0.11)],
	"STAFF ENTRY": [Color(0.45, 0.43, 0.40), Color(0.16, 0.15, 0.14)],
	"OFFICE": [Color(0.50, 0.52, 0.44), Color(0.18, 0.19, 0.15)],
	"FREEZER": [Color(0.42, 0.55, 0.64), Color(0.13, 0.18, 0.22)],
	"BLAST CELL": [Color(0.38, 0.52, 0.62), Color(0.11, 0.17, 0.22)],
	"COLD LOCKERS": [Color(0.42, 0.54, 0.62), Color(0.13, 0.18, 0.22)],
	"MASCOT ROW": [Color(0.44, 0.56, 0.64), Color(0.14, 0.19, 0.23)],
	"BASEMENT": [Color(0.36, 0.32, 0.29), Color(0.11, 0.10, 0.09)],
	"BOILER": [Color(0.38, 0.30, 0.25), Color(0.12, 0.09, 0.08)],
	"MASCOT ARCHIVE": [Color(0.40, 0.36, 0.31), Color(0.13, 0.11, 0.09)],
	"RECIPE ROOM": [Color(0.38, 0.42, 0.38), Color(0.12, 0.14, 0.12)],
	"PRODUCTION HALL": [Color(0.47, 0.39, 0.29), Color(0.17, 0.13, 0.09)],
	"WAREHOUSE": [Color(0.42, 0.38, 0.32), Color(0.15, 0.13, 0.11)],
	"PACKAGING": [Color(0.38, 0.44, 0.36), Color(0.13, 0.15, 0.11)],
	"GENERATOR ROOM": [Color(0.32, 0.31, 0.30), Color(0.11, 0.10, 0.09)],
	"LAB": [Color(0.34, 0.42, 0.40), Color(0.11, 0.14, 0.14)],
	"STORAGE": [Color(0.40, 0.42, 0.45), Color(0.14, 0.14, 0.15)],
	"PIPE ROOM": [Color(0.42, 0.36, 0.29), Color(0.16, 0.12, 0.09)],
	"CONTROL ROOM": [Color(0.35, 0.38, 0.45), Color(0.11, 0.12, 0.15)],
	"BREAK ROOM": [Color(0.45, 0.41, 0.34), Color(0.16, 0.14, 0.12)],
	"PANTRY": [Color(0.45, 0.43, 0.35), Color(0.15, 0.15, 0.12)],
}

func _floor_material() -> ShaderMaterial:
	if _floor_mat == null:
		_floor_mat = ShaderMaterial.new()
		_floor_mat.shader = FLOOR_SHADER
	return _floor_mat

func _ceiling_material() -> ShaderMaterial:
	if _ceil_mat == null:
		_ceil_mat = ShaderMaterial.new()
		_ceil_mat.shader = CEILING_SHADER
	return _ceil_mat

func _wall_material(zone_key: String) -> ShaderMaterial:
	var key := zone_key if WALL_STYLES.has(zone_key) else "default"
	if not _wall_mats.has(key):
		var m := ShaderMaterial.new()
		m.shader = WALL_SHADER
		var st: Array = WALL_STYLES[key]
		m.set_shader_parameter("base_color", st[0])
		m.set_shader_parameter("grime_color", st[1])
		_wall_mats[key] = m
	return _wall_mats[key]

func apply_graphics(preset: int) -> void:
	for l in shadow_lights:
		if is_instance_valid(l):
			l.shadow_enabled = preset >= 1
	# v12: volumetric light scattering + ground mist volumes follow the preset
	for l in vol_lights:
		if is_instance_valid(l):
			l.light_volumetric_fog_energy = float(l.get_meta("vf_base", 1.0)) if preset >= 1 else 0.0
	for m in mist_volumes:
		if is_instance_valid(m):
			m.visible = preset >= 1
	if moonlight != null:
		moonlight.shadow_enabled = preset >= 2

func tick_flicker(delta: float) -> void:
	for f in flicker_lights:
		var l: Light3D = f["l"]
		f["t"] = float(f["t"]) + delta
		var t := float(f["t"])
		var n: float = sin(t * 13.0) * 0.5 + sin(t * 7.3 + 1.7) * 0.5
		var dip := 1.0
		if n > 0.8:
			dip = 0.3 + 0.35 * abs(sin(t * 47.0))
		l.light_energy = float(f["base"]) * dip

func _init() -> void:
	grid = []
	for z in GH:
		var row: Array = []
		for x in GW:
			row.append("#")
		grid.append(row)
	for r in ROOMS:
		for z in range(int(r["z0"]), int(r["z1"]) + 1):
			for x in range(int(r["x0"]), int(r["x1"]) + 1):
				grid[z][x] = "."

func is_floor(cx: int, cz: int) -> bool:
	if cx < 0 or cz < 0 or cx >= GW or cz >= GH:
		return false
	return grid[cz][cx] == "."

func cell_of(p: Vector3) -> Vector2i:
	return Vector2i(int(floor(p.x / Cfg.CELL)), int(floor(p.z / Cfg.CELL)))

func center_of_cell(c: Vector2i) -> Vector3:
	return Vector3((c.x + 0.5) * Cfg.CELL, 0.0, (c.y + 0.5) * Cfg.CELL)

func cp(cx: int, cz: int, y: float = 0.0) -> Vector3:
	return Vector3((cx + 0.5) * Cfg.CELL, y + floor_y(cx, cz), (cz + 0.5) * Cfg.CELL)

func ceil_h(cx: int, cz: int) -> float:
	return float(ROOM_H.get(zone_at(cx, cz), Cfg.WALL_H))

func floor_y(cx: int, cz: int) -> float:
	return float(ROOM_FLOOR.get(zone_at(cx, cz), 0.0))

func ceil_at_pos(p: Vector3) -> float:
	return ceil_h(int(floor(p.x / Cfg.CELL)), int(floor(p.z / Cfg.CELL)))

func _zone_rects(zn: String) -> Array:
	# greedy rectangle cover of the floor cells owned by zone zn -> [[x0,z0,x1,z1], ...]
	var used := {}
	var rects: Array = []
	for z in GH:
		for x in GW:
			if used.has(Vector2i(x, z)) or not is_floor(x, z) or zone_at(x, z) != zn:
				continue
			var x1 := x
			while x1 + 1 < GW and not used.has(Vector2i(x1 + 1, z)) and is_floor(x1 + 1, z) and zone_at(x1 + 1, z) == zn:
				x1 += 1
			var z1 := z
			while z1 + 1 < GH:
				var ok := true
				for xx in range(x, x1 + 1):
					if used.has(Vector2i(xx, z1 + 1)) or not is_floor(xx, z1 + 1) or zone_at(xx, z1 + 1) != zn:
						ok = false
						break
				if not ok:
					break
				z1 += 1
			for zz in range(z, z1 + 1):
				for xx in range(x, x1 + 1):
					used[Vector2i(xx, zz)] = true
			rects.append([x, z, x1, z1])
	return rects

func _all_zones() -> Array:
	var seen := {}
	for z in GH:
		for x in GW:
			if is_floor(x, z):
				seen[zone_at(x, z)] = true
	return seen.keys()

func _build_ceilings(parent: Node3D) -> void:
	# one slab per zone rectangle at that room's ceiling height
	for zn in _all_zones():
		var h := float(ROOM_H.get(zn, Cfg.WALL_H))
		for r in _zone_rects(zn):
			var rw := float(r[2] - r[0] + 1) * Cfg.CELL
			var rd := float(r[3] - r[1] + 1) * Cfg.CELL
			var cx := float(r[0] + r[2] + 1) * 0.5 * Cfg.CELL
			var cz := float(r[1] + r[3] + 1) * 0.5 * Cfg.CELL
			var cm := Cfg.box(parent, Vector3(rw, 0.2, rd), Vector3(cx, h + 0.1, cz), Cfg.C_DARK)
			cm.material_override = _ceiling_material()

func _build_raised_floors(parent: Node3D) -> void:
	var fmat := _floor_material()
	for zn in ROOM_FLOOR:
		var fy := float(ROOM_FLOOR[zn])
		for r in _zone_rects(zn):
			var rw := float(r[2] - r[0] + 1) * Cfg.CELL
			var rd := float(r[3] - r[1] + 1) * Cfg.CELL
			var cx := float(r[0] + r[2] + 1) * 0.5 * Cfg.CELL
			var cz := float(r[1] + r[3] + 1) * 0.5 * Cfg.CELL
			var slab := Cfg.box(parent, Vector3(rw, fy, rd), Vector3(cx, fy * 0.5, cz), Cfg.C_FLOOR, true)
			slab.material_override = fmat
	# ramps wherever two adjacent floor cells differ in floor level
	for z in GH:
		for x in GW:
			if not is_floor(x, z):
				continue
			var fy0 := floor_y(x, z)
			for d in [Vector2i(1, 0), Vector2i(0, 1)]:
				var nx: int = x + d.x
				var nz: int = z + d.y
				if nx >= GW or nz >= GH or not is_floor(nx, nz):
					continue
				var fy1 := floor_y(nx, nz)
				if abs(fy1 - fy0) < 0.01:
					continue
				if fy0 < fy1:
					_add_ramp(parent, Vector2i(x, z), Vector2i(nx, nz), fmat)
				else:
					_add_ramp(parent, Vector2i(nx, nz), Vector2i(x, z), fmat)

func _add_ramp(parent: Node3D, low: Vector2i, high: Vector2i, mat: Material) -> void:
	var d := Vector3(float(high.x - low.x), 0.0, float(high.y - low.y))
	var rise := floor_y(high.x, high.y) - floor_y(low.x, low.y)
	var c := center_of_cell(low)
	var length := sqrt(Cfg.CELL * Cfg.CELL + rise * rise)
	var yaw := atan2(-d.z, d.x)
	var tilt := atan2(rise, Cfg.CELL)
	var basis := Basis(Vector3.UP, yaw) * Basis(Vector3(0, 0, 1), tilt)
	var xf := Transform3D(basis, Vector3(c.x, rise * 0.5 - 0.06, c.z))
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(length, 0.12, Cfg.CELL)
	mi.mesh = bm
	mi.material_override = mat
	mi.transform = xf
	parent.add_child(mi)
	var sb := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = Vector3(length, 0.12, Cfg.CELL)
	cs.shape = bs
	sb.add_child(cs)
	sb.transform = xf
	parent.add_child(sb)

const SAFE_SEALS := []

func _build_safe_seals(parent: Node3D) -> void:
	# the SAFE ROOM touches the corridor / lobby / generator on several cells: wall them all off
	# except the single doorway cell (6,30) <-> (7,30), where the gate stands
	for pair in SAFE_SEALS:
		var a: Vector2i = pair[0]
		var b: Vector2i = pair[1]
		var h := ceil_h(a.x, a.y)
		var wm := _wall_material("SAFE ROOM")
		var bx: MeshInstance3D
		if a.x != b.x:
			var xb := float(maxi(a.x, b.x)) * Cfg.CELL
			bx = Cfg.box(parent, Vector3(0.26, h, Cfg.CELL), Vector3(xb, h * 0.5, (a.y + 0.5) * Cfg.CELL), Cfg.C_WALL)
		else:
			var zb := float(maxi(a.y, b.y)) * Cfg.CELL
			bx = Cfg.box(parent, Vector3(Cfg.CELL, h, 0.26), Vector3((a.x + 0.5) * Cfg.CELL, h * 0.5, zb), Cfg.C_WALL)
		bx.material_override = wm

func _build_bulkheads(parent: Node3D) -> void:
	# wall bands between two zones of different ceiling height (closes the gap above the lower ceiling)
	for z in GH:
		for x in GW:
			if not is_floor(x, z):
				continue
			var ha := ceil_h(x, z)
			for d in [Vector2i(1, 0), Vector2i(0, 1)]:
				var nx: int = x + d.x
				var nz: int = z + d.y
				if nx >= GW or nz >= GH or not is_floor(nx, nz):
					continue
				var hb := ceil_h(nx, nz)
				if abs(hb - ha) < 0.05:
					continue
				var lo := minf(ha, hb)
				var hi := maxf(ha, hb)
				var c := center_of_cell(Vector2i(x, z))
				var wm := _wall_material(zone_at(nx, nz) if hb > ha else zone_at(x, z))
				var size := Vector3(0.24, hi - lo, Cfg.CELL) if d.x == 1 else Vector3(Cfg.CELL, hi - lo, 0.24)
				var pos := c + Vector3(float(d.x) * Cfg.CELL * 0.5, (lo + hi) * 0.5, float(d.y) * Cfg.CELL * 0.5)
				var bx := Cfg.box(parent, size, pos, Cfg.C_WALL)
				bx.material_override = wm

func zone_at(cx: int, cz: int) -> String:
	var name := "CORRIDOR"
	for r in ROOMS:
		if cx >= int(r["x0"]) and cx <= int(r["x1"]) and cz >= int(r["z0"]) and cz <= int(r["z1"]):
			if r["n"] != "CORRIDOR":
				return r["n"]
			name = "CORRIDOR"
	return name

func zone_name_at_pos(p: Vector3) -> String:
	var c := cell_of(p)
	return zone_at(c.x, c.y)

func nav_floor(cx: int, cz: int) -> bool:
	# floor the stalker may walk on: the SAFE ROOM is excluded
	return is_floor(cx, cz) and zone_at(cx, cz) != "SAFE ROOM"

func bfs(from_c: Vector2i, to_c: Vector2i) -> Array:
	if from_c == to_c:
		return []
	if not nav_floor(to_c.x, to_c.y):
		return []
	if not nav_floor(from_c.x, from_c.y):
		return []
	var prev: Dictionary = {}
	prev[from_c] = from_c
	var q: Array = [from_c]
	var qi := 0
	while qi < q.size():
		var cur: Vector2i = q[qi]
		qi += 1
		if cur == to_c:
			break
		for d in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
			var n: Vector2i = cur + d
			if nav_floor(n.x, n.y) and not prev.has(n):
				prev[n] = cur
				q.append(n)
	if not prev.has(to_c):
		return []
	var path: Array = []
	var c: Vector2i = to_c
	while c != from_c:
		path.push_front(c)
		c = prev[c]
	return path

func random_floor_cell(rng: RandomNumberGenerator) -> Vector2i:
	for i in 400:
		var c := Vector2i(rng.randi_range(0, GW - 1), rng.randi_range(0, GH - 1))
		if nav_floor(c.x, c.y):
			return c
	return Vector2i(5, 26)

func build(parent: Node3D) -> void:
	var cw := GW * Cfg.CELL
	var ch := GH * Cfg.CELL
	var mx := cw * 0.5
	var mz := ch * 0.5
	# floor + ceiling
	var fm := Cfg.box(parent, Vector3(cw, 0.2, ch), Vector3(mx, -0.1, mz), Cfg.C_FLOOR, true)
	fm.material_override = _floor_material()
	# v13: per-room ceilings (varied heights), raised floor platforms + ramps, bulkhead bands
	_build_ceilings(parent)
	_build_raised_floors(parent)
	_build_bulkheads(parent)
	_build_safe_seals(parent)
	# walls (per-zone painted-wall shader) — height follows the room ceiling, base follows the floor level
	for z in GH:
		for x in GW:
			if not is_floor(x, z):
				continue
			var c := center_of_cell(Vector2i(x, z))
			var wm := _wall_material(zone_at(x, z))
			var fy := floor_y(x, z)
			var h := ceil_h(x, z) - fy
			var wy := fy + h * 0.5
			if not is_floor(x, z - 1):
				var w1 := Cfg.box(parent, Vector3(Cfg.CELL, h, 0.25), c + Vector3(0, wy, -Cfg.CELL * 0.5), Cfg.C_WALL, true)
				w1.material_override = wm
			if not is_floor(x, z + 1):
				var w2 := Cfg.box(parent, Vector3(Cfg.CELL, h, 0.25), c + Vector3(0, wy, Cfg.CELL * 0.5), Cfg.C_WALL, true)
				w2.material_override = wm
			if not is_floor(x - 1, z):
				var w3 := Cfg.box(parent, Vector3(0.25, h, Cfg.CELL), c + Vector3(-Cfg.CELL * 0.5, wy, 0), Cfg.C_WALL, true)
				w3.material_override = wm
			if not is_floor(x + 1, z):
				var w4 := Cfg.box(parent, Vector3(0.25, h, Cfg.CELL), c + Vector3(Cfg.CELL * 0.5, wy, 0), Cfg.C_WALL, true)
				w4.material_override = wm
	# lights + modelled lamp fixtures (kit_lamp.glb): spot pools down + weak fill bounce.
	# every 2nd key light casts shadows; every 5th flickers (not all of them).
	for i in LIGHTS.size():
		var L = LIGHTS[i]
		var p := cp(int(L[0]), int(L[1]))
		var col: Color = L[2]
		var e_base := float(L[3])
		var rng := float(L[4])
		var li := SpotLight3D.new()
		var chh := ceil_h(int(L[0]), int(L[1]))
		var hf: float = clampf(chh / 3.6, 1.0, 2.6)      # v19: taller ceilings -> longer, stronger beams
		li.position = Vector3(p.x, chh - 0.17, p.z)
		li.rotation_degrees = Vector3(-90.0, 0.0, 0.0)
		li.light_color = col
		li.light_energy = e_base * 4.6 * lerpf(1.0, 1.6, clampf((hf - 1.0) / 1.4, 0.0, 1.0))
		li.spot_range = rng * 1.15 * maxf(1.0, hf * 0.80)
		li.spot_angle = 68.0 + 10.0 * clampf((hf - 1.0) / 1.4, 0.0, 1.0)
		li.spot_angle_attenuation = 1.25
		li.spot_attenuation = 1.35
		li.light_specular = 0.65
		# v12: haze cones under the lamps (volumetric fog energy), stronger on key lights
		li.light_volumetric_fog_energy = 1.15 if e_base >= 0.9 else 0.55
		li.set_meta("vf_base", li.light_volumetric_fog_energy)
		vol_lights.append(li)
		parent.add_child(li)
		if e_base >= 0.9 and i % 2 == 0 and _shadow_budget > 0:
			li.shadow_enabled = true
			li.shadow_bias = 0.05
			li.shadow_blur = 1.4
			shadow_lights.append(li)
			_shadow_budget -= 1
		if i % 5 == 2:
			all_lights.append(li)
		flicker_lights.append({"l": li, "base": li.light_energy, "t": float(i) * 0.71})
		# dim bounce fill so ceiling/side walls don't go pitch black (no shadows, cheap)
		if i % 2 == 0:
			var fill := Cfg.omni(parent, Vector3(p.x, chh - 0.85, p.z), col, e_base * 0.38 * (0.9 + 0.11 * hf), rng * 0.5 * maxf(1.0, hf * 0.8))
			fill.light_specular = 0.0
		# modelled industrial lamp housing + emissive tubes
		var along_z: bool = (not is_floor(int(L[0]) - 1, int(L[1]))) or (not is_floor(int(L[0]) + 1, int(L[1])))
		Cfg.spawn_prop("res://assets/models/kit_lamp.glb", parent, Vector3(p.x, chh, p.z), PI * 0.5 if along_z else 0.0)
	# props
	for P in PROPS:
		var pp := cp(int(P[0]), int(P[1]))
		Cfg.box(parent, Vector3(float(P[2]), float(P[3]), float(P[4])),
			Vector3(pp.x, float(P[3]) * 0.5, pp.z), P[5], bool(P[6]))
	# CHILLBITE banner on the hall north wall
	_decor_fb(parent)
	_decor8(parent)
	_build_windows(parent)
	_dust(parent)
	_mist(parent)

func _puddle_mat(col: Color) -> ShaderMaterial:
	var key := str(col)
	if _puddle_mats.has(key):
		return _puddle_mats[key]
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/puddle_ripple.gdshader")
	m.set_shader_parameter("tint", col)
	_puddle_mats[key] = m
	return m

func _mist(parent: Node3D) -> void:
	# v20 (FROSTBITE): one fog volume per room, sized from the room rect
	var spots := []
	for r in ROOMS:
		if str(r["n"]) == "CORRIDOR" or str(r["n"]) == "SAFE ROOM":
			continue
		spots.append([int(r["x0"]), int(r["z0"]), int(r["x1"]), int(r["z1"])])
	for sp in spots:
		var q0 := cp(int(sp[0]), int(sp[1]))
		var q1 := cp(int(sp[2]), int(sp[3]))
		var fv := FogVolume.new()
		fv.shape = RenderingServer.FOG_VOLUME_SHAPE_BOX
		fv.size = Vector3(absf(q1.x - q0.x) + 3.0, 1.3, absf(q1.z - q0.z) + 3.0)
		var fm := FogMaterial.new()
		fm.density = 0.22
		fm.albedo = Color(0.62, 0.68, 0.74)
		fm.height_falloff = 2.2
		fm.edge_fade = 0.45
		fv.material = fm
		fv.position = Vector3((q0.x + q1.x) * 0.5, 0.5, (q0.z + q1.z) * 0.5)
		parent.add_child(fv)
		mist_volumes.append(fv)
	return
	for sp in spots:
		var p := cp(int(sp[0]), int(sp[1]))
		var fv := FogVolume.new()
		fv.shape = RenderingServer.FOG_VOLUME_SHAPE_BOX
		fv.size = Vector3(float(sp[2]), 1.3, float(sp[3]))
		var fm := FogMaterial.new()
		fm.density = 0.22
		fm.albedo = Color(0.62, 0.68, 0.74)
		fm.height_falloff = 2.2
		fm.edge_fade = 0.45
		fv.material = fm
		fv.position = Vector3(p.x, 0.5, p.z)
		parent.add_child(fv)
		mist_volumes.append(fv)

func _rot_for(n: Vector3) -> float:
	# yaw that makes a prop's -Z front face direction n
	return atan2(-n.x, -n.z)

func _is_corridor_cell(x: int, z: int) -> bool:
	for r in ROOMS:
		if str(r["n"]) == "CORRIDOR" and x >= int(r["x0"]) and x <= int(r["x1"]) and z >= int(r["z0"]) and z <= int(r["z1"]):
			return true
	return false

func _dust(parent: Node3D) -> void:
	# v12: floating dust motes — soft radial dots that fade in/out (alpha curve) + turbulence drift
	var g := Gradient.new()
	g.set_color(0, Color(1, 1, 1, 1))
	g.set_color(1, Color(1, 1, 1, 0))
	var tex := GradientTexture2D.new()
	tex.gradient = g
	tex.fill = GradientTexture2D.FILL_RADIAL
	tex.fill_from = Vector2(0.5, 0.5)
	tex.fill_to = Vector2(1.0, 0.5)
	tex.width = 64
	tex.height = 64
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	mat.billboard_keep_scale = true
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.albedo_texture = tex
	mat.albedo_color = Color(0.88, 0.91, 0.90, 0.17)
	mat.vertex_color_use_as_albedo = true
	mat.distance_fade_mode = BaseMaterial3D.DISTANCE_FADE_PIXEL_DITHER
	mat.distance_fade_min_distance = 0.4
	mat.distance_fade_max_distance = 1.6
	mat.disable_receive_shadows = true
	var quad := QuadMesh.new()
	quad.size = Vector2(0.024, 0.024)
	quad.material = mat
	var curve := Curve.new()
	curve.add_point(Vector2(0.0, 0.0))
	curve.add_point(Vector2(0.15, 1.0))
	curve.add_point(Vector2(0.75, 1.0))
	curve.add_point(Vector2(1.0, 0.0))
	var ct := CurveTexture.new()
	ct.curve = curve
	var spots := [[14, 10], [18, 12], [20, 14], [10, 3], [27, 11], [31, 12], [18, 19], [21, 22], [11, 15], [19, 9]]
	for sp in spots:
		var p := cp(int(sp[0]), int(sp[1]))
		var gp := GPUParticles3D.new()
		gp.amount = 90
		gp.lifetime = 13.0
		gp.preprocess = 13.0
		gp.randomness = 0.8
		gp.visibility_aabb = AABB(Vector3(-6, -3.5, -6), Vector3(12, 7, 12))
		var pm := ParticleProcessMaterial.new()
		pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
		pm.emission_box_extents = Vector3(4.0, 1.6, 4.0)
		pm.direction = Vector3.UP
		pm.spread = 180.0
		pm.initial_velocity_min = 0.02
		pm.initial_velocity_max = 0.08
		pm.gravity = Vector3.ZERO
		pm.scale_min = 0.5
		pm.scale_max = 1.6
		pm.turbulence_enabled = true
		pm.turbulence_noise_strength = 0.4
		pm.turbulence_noise_scale = 4.0
		pm.turbulence_noise_speed = Vector3(0.03, 0.01, 0.03)
		pm.turbulence_influence_min = 0.05
		pm.turbulence_influence_max = 0.2
		pm.alpha_curve = ct
		pm.color = Color(0.92, 0.95, 0.93, 1.0)
		gp.process_material = pm
		gp.draw_pass_1 = quad
		gp.position = Vector3(p.x, 1.7, p.z)
		gp.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		parent.add_child(gp)

func _wall_origin(cell: Vector2i, n: Vector3) -> Vector3:
	return cp(cell.x, cell.y) + n * (Cfg.CELL * 0.5 - 0.125 + 0.012)

func _find_wall_spot(c: Vector2i, max_d: int = 8) -> Array:
	# nearest wall face around a cell -> [[inward normal], distance in cells]
	var dirs := [Vector3(0, 0, 1), Vector3(0, 0, -1), Vector3(1, 0, 0), Vector3(-1, 0, 0)]
	var steps := [Vector2i(0, -1), Vector2i(0, 1), Vector2i(-1, 0), Vector2i(1, 0)]
	var best: Array = []
	var best_d := 999
	for k in 4:
		for d in range(1, max_d + 1):
			var cc: Vector2i = c + steps[k] * d
			if not is_floor(cc.x, cc.y):
				if d < best_d:
					best_d = d
					best = [dirs[k], d]
				break
	return best

func _decor6(parent: Node3D) -> void:
	# ---- modular kit dressing: wall props, structural columns, ceiling ducts (corridors)
	var P := "res://assets/models/"
	var seq_wall := ["kit_vent", "kit_extinguisher", "kit_panel", "kit_vent", "kit_pipes", "kit_vent", "kit_extinguisher"]
	var wi := 0
	for r in ROOMS:
		if str(r["n"]) != "CORRIDOR":
			continue
		var x0 := int(r["x0"]); var x1 := int(r["x1"]); var z0 := int(r["z0"]); var z1 := int(r["z1"])
		var horiz := (x1 - x0) >= (z1 - z0)
		var length := (x1 - x0 + 1) if horiz else (z1 - z0 + 1)
		for i in length:
			var c := Vector2i(x0 + i, (z0 + z1) / 2) if horiz else Vector2i((x0 + x1) / 2, z0 + i)
			# --- wall props every 2 cells, alternating wall + prop kind
			if i % 2 == 0:
				var side: int = ((i / 2) + (0 if horiz else 1)) % 2
				var cc := Vector2i(c.x, z0 if side == 0 else z1) if horiz else Vector2i(x0 if side == 0 else x1, c.y)
				var n: Vector3 = (Vector3(0, 0, 1) if side == 0 else Vector3(0, 0, -1)) if horiz else (Vector3(1, 0, 0) if side == 0 else Vector3(-1, 0, 0))
				var wc := cc + (Vector2i(0, -1) if side == 0 else Vector2i(0, 1)) if horiz else cc + (Vector2i(-1, 0) if side == 0 else Vector2i(1, 0))
				if not is_floor(wc.x, wc.y):
					var kind: String = seq_wall[wi % seq_wall.size()]
					wi += 1
					var wp := _wall_origin(cc, n)
					var by := 2.15
					if kind == "kit_panel":
						by = 1.52
					elif kind == "kit_pipes":
						by = 0.0
					elif kind == "kit_extinguisher":
						by = 1.42
					Cfg.spawn_prop(P + kind + ".glb", parent, Vector3(wp.x, by, wp.z), _rot_for(n))
			# --- structural columns every 4 cells against the opposite wall
			if i % 4 == 1:
				var cc2 := Vector2i(c.x, z1) if horiz else Vector2i(x1, c.y)
				var n2: Vector3 = Vector3(0, 0, -1) if horiz else Vector3(-1, 0, 0)
				var wc2 := cc2 + (Vector2i(0, 1) if horiz else Vector2i(1, 0))
				if not is_floor(wc2.x, wc2.y):
					var cp2 := cp(cc2.x, cc2.y) + n2 * (Cfg.CELL * 0.5 - 0.125 - 0.15)
					Cfg.spawn_prop(P + "kit_column.glb", parent, Vector3(cp2.x, 0.0, cp2.z), 0.0)
			# --- ceiling duct every 5 cells
			if i % 5 == 2:
				var dcp := cp(c.x, c.y)
				Cfg.spawn_prop(P + "kit_duct.glb", parent, Vector3(dcp.x, ceil_h(c.x, c.y), dcp.z), 0.0 if horiz else PI * 0.5)
	# ---- STORAGE: steel racks along the west wall (replace the old plain boxes)
	for zc in [32.8, 34.2, 43.0, 44.4, 49.0, 50.4]:
		Cfg.spawn_prop(P + "kit_shelf.glb", parent, Vector3(2.635, 0.0, zc), -PI * 0.5)
		Cfg.add_box_collider(parent, Vector3(0.5, 2.0, 1.44), Vector3(2.88, 1.0, zc))
	# pantry shelf unit along the west wall
	Cfg.spawn_prop(P + "kit_shelf.glb", parent, Vector3(2.635, 0.0, 6.25), -PI * 0.5)
	Cfg.add_box_collider(parent, Vector3(0.5, 2.0, 1.44), Vector3(2.88, 1.0, 6.25))
	# break-room table shelf (east wall of the break room)
	Cfg.spawn_prop(P + "kit_shelf.glb", parent, Vector3(24.865, 0.0, 13.0), PI * 0.5)
	Cfg.add_box_collider(parent, Vector3(0.5, 2.0, 1.44), Vector3(24.62, 1.0, 13.0))
	# ---- lockers: break room (west wall) + lobby (north wall)
	Cfg.spawn_prop(P + "kit_lockers.glb", parent, Vector3(2.63, 0.0, 20.2), -PI * 0.5)
	Cfg.add_box_collider(parent, Vector3(0.55, 1.9, 1.3), Vector3(2.89, 0.95, 20.2))
	Cfg.spawn_prop(P + "kit_lockers.glb", parent, Vector3(23.2, 0.0, 60.14), PI)
	Cfg.add_box_collider(parent, Vector3(1.3, 1.9, 0.55), Vector3(23.2, 0.95, 60.40))
	# ---- pipe runs: pipe room north wall, hall south wall, generator room north wall
	var pp1 := _wall_origin(Vector2i(31, 18), Vector3(0, 0, 1))
	Cfg.spawn_prop(P + "kit_pipes.glb", parent, Vector3(pp1.x, 0.0, pp1.z), PI)
	var pp2 := _wall_origin(Vector2i(22, 14), Vector3(0, 0, -1))
	Cfg.spawn_prop(P + "kit_pipes.glb", parent, Vector3(pp2.x, 0.0, pp2.z), 0.0)
	var pp3 := _wall_origin(Vector2i(10, 32), Vector3(0, 0, 1))
	Cfg.spawn_prop(P + "kit_pipes.glb", parent, Vector3(pp3.x, 0.0, pp3.z), PI)
	# ---- caution signs beside the melt puddles
	for cg in [[22, 9], [31, 12], [34, 6], [41, 21], [8, 18], [17, 20]]:
		var cgp := cp(int(cg[0]), int(cg[1]))
		Cfg.spawn_prop(P + "kit_caution.glb", parent, Vector3(cgp.x + 0.9, 0.0, cgp.z + 0.4), 0.6)

func _decor7(parent: Node3D) -> void:
	# ---- steel doors on solid room walls (openings to corridors are left open)
	var P := "res://assets/models/"
	var placed: Array = []
	var total := 0
	for r in ROOMS:
		if str(r["n"]) == "CORRIDOR":
			continue
		var x0 := int(r["x0"]); var x1 := int(r["x1"]); var z0 := int(r["z0"]); var z1 := int(r["z1"])
		var sides: Array = []
		for x in range(x0, x1 + 1):
			sides.append([Vector2i(x, z0), Vector2i(x, z0 - 1), Vector3(0, 0, 1)])
			sides.append([Vector2i(x, z1), Vector2i(x, z1 + 1), Vector3(0, 0, -1)])
		for z in range(z0, z1 + 1):
			sides.append([Vector2i(x0, z), Vector2i(x0 - 1, z), Vector3(1, 0, 0)])
			sides.append([Vector2i(x1, z), Vector2i(x1 + 1, z), Vector3(-1, 0, 0)])
		var groups := {}
		for s in sides:
			var out: Vector2i = s[1]
			if is_floor(out.x, out.y):
				continue
			var n: Vector3 = s[2]
			var key := "%s_%s" % [str(n), str(s[0].x if absf(n.x) > 0.5 else s[0].y)]
			if not groups.has(key):
				groups[key] = []
			groups[key].append(s)
		var room_doors := 0
		for key in groups:
			if room_doors >= 2 or total >= 16:
				break
			var arr: Array = groups[key]
			var mid: Array = arr[arr.size() / 2]
			var nrm: Vector3 = mid[2]
			var wc: Vector2i = mid[0]
			var wp := cp(wc.x, wc.y) + nrm * (Cfg.CELL * 0.5 - 0.125 + 0.02)
			var ok := true
			for q in placed:
				if (Vector3(q.x, 0, q.y) - Vector3(wp.x, 0, wp.z)).length() < 4.5:
					ok = false
			if not ok:
				continue
			placed.append(Vector2(wp.x, wp.z))
			Cfg.spawn_prop(P + "kit_door.glb", parent, Vector3(wp.x, 0.0, wp.z), _rot_for(nrm))
			room_doors += 1
			total += 1

func _decor5(parent: Node3D) -> void:
	# Blender-authored set-dressing models: cone signs + steel barrels
	for sp in [[1, 25, 0.0], [20, 13, 3.14]]:
		var p := cp(int(sp[0]), int(sp[1]))
		var sg := Cfg.spawn_model("res://assets/models/cone_sign.glb", parent, 2.75)
		if sg != null:
			sg.position = Vector3(p.x, sg.position.y, p.z)
			sg.rotation.y = float(sp[2])
	for bp in [[11, 19], [33, 13], [58, 4], [22, 20]]:
		var p2 := cp(int(bp[0]), int(bp[1]))
		var br := Cfg.spawn_model("res://assets/models/barrel.glb", parent, 0.94)
		if br != null:
			br.position = Vector3(p2.x, br.position.y, p2.z)

func _decor4(parent: Node3D) -> void:
	# --- cable trays + conduits along every corridor ceiling ---
	for r in ROOMS:
		if str(r["n"]) != "CORRIDOR":
			continue
		var x0 := int(r["x0"]); var x1 := int(r["x1"]); var z0 := int(r["z0"]); var z1 := int(r["z1"])
		var cxm := (x0 + x1 + 1) * 0.5 * Cfg.CELL
		var czm := (z0 + z1 + 1) * 0.5 * Cfg.CELL
		var lx := (x1 - x0 + 1) * Cfg.CELL
		var lz := (z1 - z0 + 1) * Cfg.CELL
		if lx >= lz:
			Cfg.box(parent, Vector3(lx * 0.92, 0.06, 0.3), Vector3(cxm, 3.44, czm + 0.5), Color(0.07, 0.075, 0.08))
			var cab := Cfg.cyl(parent, 0.035, 0.035, lx * 0.9, Vector3(cxm, 3.38, czm + 0.5), Color(0.10, 0.10, 0.11))
			cab.rotation_degrees = Vector3(0, 0, 90)
			var cab2 := Cfg.cyl(parent, 0.025, 0.025, lx * 0.9, Vector3(cxm, 3.32, czm + 0.62), Color(0.17, 0.10, 0.08))
			cab2.rotation_degrees = Vector3(0, 0, 90)
		else:
			Cfg.box(parent, Vector3(0.3, 0.06, lz * 0.92), Vector3(cxm + 0.5, 3.44, czm), Color(0.07, 0.075, 0.08))
			var cab3 := Cfg.cyl(parent, 0.035, 0.035, lz * 0.9, Vector3(cxm + 0.5, 3.38, czm), Color(0.10, 0.10, 0.11))
			cab3.rotation_degrees = Vector3(90, 0, 0)
			var cab4 := Cfg.cyl(parent, 0.025, 0.025, lz * 0.9, Vector3(cxm + 0.62, 3.32, czm), Color(0.17, 0.10, 0.08))
			cab4.rotation_degrees = Vector3(90, 0, 0)

func _decor3(parent: Node3D) -> void:
	# ===== WAREHOUSE: shelf rows + pallet stacks =====
	for zc in [5, 11]:
		for xc in [48, 53, 58]:
			var p := cp(xc, zc)
			var srot: float = PI if zc == 5 else 0.0
			Cfg.spawn_prop("res://assets/models/kit_shelf.glb", parent, Vector3(p.x - 0.72, 0.0, p.z), srot)
			Cfg.spawn_prop("res://assets/models/kit_shelf.glb", parent, Vector3(p.x + 0.72, 0.0, p.z), srot)
			Cfg.add_box_collider(parent, Vector3(3.0, 2.0, 0.5), Vector3(p.x, 1.0, p.z))
	for pl in [[47, 4], [60, 4], [47, 13], [57, 13]]:
		var p2 := cp(int(pl[0]), int(pl[1]))
		Cfg.box(parent, Vector3(0.95, 0.75, 0.95), Vector3(p2.x, 0.38, p2.z), Color(0.55, 0.42, 0.28), true)
		Cfg.box(parent, Vector3(0.8, 0.55, 0.8), Vector3(p2.x, 1.02, p2.z), Color(0.6, 0.48, 0.3))

	# ===== PACKAGING: conveyor + cartons =====
	var pc := cp(51, 20)
	Cfg.box(parent, Vector3(11.0, 0.65, 1.1), Vector3(pc.x, 0.33, pc.z), Color(0.25, 0.26, 0.28), true)
	for cb in 4:
		Cfg.box(parent, Vector3(0.6, 0.45, 0.6), Vector3(pc.x - 4.0 + cb * 2.6, 0.9, pc.z), Color(0.7, 0.55, 0.35))
	for st in 3:
		Cfg.box(parent, Vector3(0.9, 0.7, 0.9), Vector3(cp(55, 24).x + st * 1.1, 0.35, cp(55, 24).z), Color(0.62, 0.5, 0.32), true)

	# ===== GENERATOR ROOM =====
	var gc := cp(5, 34)
	Cfg.box(parent, Vector3(3.2, 1.9, 1.4), Vector3(gc.x, 0.95, gc.z), Color(0.35, 0.32, 0.28), true)
	Cfg.box(parent, Vector3(1.0, 0.5, 0.1), Vector3(gc.x, 1.4, gc.z + 0.72), Color(1.0, 0.7, 0.3), false, 0.8)
	Cfg.cyl(parent, 0.45, 0.45, 2.4, Vector3(gc.x + 2.2, 1.2, gc.z), Color(0.45, 0.4, 0.34))
	Cfg.box(parent, Vector3(1.2, 1.0, 0.8), Vector3(cp(9, 37).x, 0.5, cp(9, 37).z), Color(0.4, 0.36, 0.3), true)

	# ===== LAB: counters + glowing glassware =====
	var lc := cp(21, 33)
	Cfg.box(parent, Vector3(7.0, 0.95, 1.0), Vector3(lc.x, 0.48, lc.z), Color(0.72, 0.76, 0.8), true)
	for gl in 4:
		Cfg.cyl(parent, 0.11, 0.11, 0.42, Vector3(lc.x - 2.4 + gl * 1.4, 1.16, lc.z), Color(0.45, 0.95, 0.85), 0.8)
	Cfg.box(parent, Vector3(3.4, 1.0, 0.9), Vector3(cp(26, 37).x, 0.5, cp(26, 37).z), Color(0.6, 0.64, 0.68), true)
	for g2 in 3:
		Cfg.cyl(parent, 0.16, 0.16, 0.55, Vector3(cp(26, 37).x - 1.0 + g2 * 1.0, 1.28, cp(26, 37).z), Color(0.5, 0.85, 1.0), 0.6)

	# ===== extra melt puddles in the new wing =====
	for pd in [[50, 9, 1.2, 0], [44, 21, 0.9, 1], [52, 16, 1.0, 2], [5, 30, 0.9, 0]]:
		var p3 := cp(int(pd[0]), int(pd[1]))
		puddle_pos.append(Vector3(p3.x, 0.0, p3.z))
		var pcol2: Color = [Color(0.93, 0.85, 0.78), Color(0.93, 0.62, 0.7), Color(0.45, 0.28, 0.16)][int(pd[3])]
		var pmesh2 := Cfg.cyl(parent, float(pd[2]), float(pd[2]), 0.02, Vector3(p3.x, 0.015, p3.z), pcol2)
		pmesh2.material_override = _puddle_mat(pcol2)

func _decor2(parent: Node3D) -> void:
	# --- ceiling beams across the production hall ---
	for bx in [55.0, 61.25, 67.5, 73.75, 80.0, 86.25]:
		Cfg.box(parent, Vector3(0.28, 0.28, 26.0), Vector3(bx, ceil_at_pos(Vector3(bx, 0, 23.75)) - 0.14, 23.75), Color(0.08, 0.09, 0.1))

	# --- machine extras: cooling fins, chimney, ladder, gauge, neon sign, trays ---
	var hx := 68.75
	var hz := 16.25
	# ribbed cooling unit on the right flank
	for i in 9:
		Cfg.box(parent, Vector3(0.55, 0.09, 2.3), Vector3(hx + 3.6, 0.45 + i * 0.30, hz - 3.2), Color(0.52, 0.58, 0.62))
	Cfg.box(parent, Vector3(0.9, 3.4, 2.6), Vector3(hx + 4.0, 1.7, hz - 3.2), Color(0.22, 0.26, 0.30), true)
	# ladder (rails + rungs) on the left of the machine
	for sxx in [-0.28, 0.28]:
		Cfg.box(parent, Vector3(0.07, 3.2, 0.07), Vector3(hx - 3.2 + sxx, 1.6, hz - 1.6), Color(0.55, 0.55, 0.58))
	for i in 6:
		Cfg.box(parent, Vector3(0.56, 0.05, 0.05), Vector3(hx - 3.2, 0.45 + i * 0.52, hz - 1.6), Color(0.55, 0.55, 0.58))
	# pressure gauge on the machine front
	var gg := Cfg.cyl(parent, 0.26, 0.26, 0.06, Vector3(hx - 1.6, 2.3, hz - 1.56), Color(0.9, 0.9, 0.85))
	gg.rotation_degrees = Vector3(90, 0, 0)
	Cfg.box(parent, Vector3(0.04, 0.22, 0.02), Vector3(hx - 1.6, 2.3, hz - 1.50), Color(0.8, 0.1, 0.1))
	# neon ice-cream sign above the machine (cone + swirl + cherry)
	Cfg.cyl(parent, 0.02, 0.34, 0.7, Vector3(hx, 2.95, hz - 4.4), Color(0.95, 0.78, 0.35), 1.2)
	Cfg.sphere(parent, 0.30, Vector3(hx, 3.35, hz - 4.4), Color(1.0, 0.45, 0.6), 1.2)
	Cfg.sphere(parent, 0.11, Vector3(hx, 3.72, hz - 4.4), Color(0.85, 0.1, 0.15), 1.2)
	# trays riding the conveyor belt
	for ti in 4:
		Cfg.box(parent, Vector3(0.7, 0.12, 0.9), Vector3(66.3 + ti * 1.75, 0.82, 26.25), Color(0.30, 0.31, 0.34))

	# --- lobby: reception desk + exit sign ---
	Cfg.box(parent, Vector3(3.0, 1.05, 0.9), Vector3(11.25, 0.52, 62.4), Color(0.35, 0.3, 0.26), true)
	Cfg.box(parent, Vector3(0.08, 0.35, 1.1), Vector3(22.3, 2.85, 65.0), Color(0.2, 0.95, 0.4), false, 1.4)

	# --- control room: glowing monitors ---
	for mi in 3:
		Cfg.box(parent, Vector3(0.7, 0.45, 0.06), Vector3(56.0 + mi * 1.1, 1.55, 56.6),
			[Color(0.2, 0.9, 0.5), Color(0.3, 0.7, 1.0), Color(1.0, 0.6, 0.3)][mi], false, 1.2)

	# --- pipe room: tanks + valve wheels ---
	for tk in [[72.5, 50.5], [74.0, 50.5]]:
		Cfg.cyl(parent, 0.55, 0.55, 1.9, Vector3(tk[0], 0.95, tk[1]), Color(0.5, 0.42, 0.32))
	for vw in [[80.0, 45.6], [86.0, 45.6]]:
		var v := Cfg.cyl(parent, 0.3, 0.3, 0.08, Vector3(vw[0], 2.4, vw[1]), Color(0.8, 0.3, 0.2))
		v.rotation_degrees = Vector3(90, 0, 0)

	# --- cooler: stacked boxes ---
	Cfg.box(parent, Vector3(1.2, 0.8, 0.8), Vector3(95.5, 0.4, 50.0), Color(0.75, 0.85, 0.95))
	Cfg.box(parent, Vector3(1.0, 0.6, 0.7), Vector3(95.5, 1.1, 50.0), Color(0.75, 0.85, 0.95))

	# --- break room: wall TV ---
	Cfg.box(parent, Vector3(1.4, 0.8, 0.08), Vector3(13.75, 2.2, 10.35), Color(0.1, 0.1, 0.12))
	Cfg.box(parent, Vector3(1.2, 0.62, 0.03), Vector3(13.75, 2.2, 10.42), Color(0.25, 0.5, 0.65), false, 0.8)

	# --- pantry: canisters on the shelf ---
	for ci in 4:
		Cfg.cyl(parent, 0.11, 0.11, 0.28, Vector3(2.72 + (ci % 2) * 0.24, 2.15, 5.85 + (ci / 2) * 0.62),
			[Cfg.C_CREAM, Cfg.C_CHOCOLATE, Cfg.C_PINK, Cfg.C_MINT][ci])

func _decor(parent: Node3D) -> void:
	# --- floating room signs (billboard) ---
	var signs := [
		["LOBBY", 5, 26, 3.1], ["STORAGE", 6, 16, 3.1], ["PANTRY", 5, 2, 3.1],
		["BREAK ROOM", 5, 6, 3.1], ["CONTROL ROOM", 22, 20, 3.1], ["PIPE ROOM", 31, 20, 3.1],
		["COOLER", 39, 20, 3.1], ["PRODUCTION HALL", 27, 9, 3.25],
		["WAREHOUSE", 53, 8, 3.1], ["PACKAGING", 52, 22, 3.1],
		["GENERATOR ROOM", 6, 35, 3.1], ["LAB", 22, 35, 3.1],
	]
	for s in signs:
		var c := Vector2i(int(s[1]), int(s[2]))
		var spot := _find_wall_spot(c)
		if spot.is_empty():
			continue
		var n: Vector3 = spot[0]
		var dist: int = spot[1]
		var wallp := cp(c.x, c.y) + n * (float(dist) * Cfg.CELL - Cfg.CELL * 0.5 - 0.125 + 0.03)
		var y := 2.72 if float(s[3]) > 3.0 else 2.55
		var ry := _rot_for(n)
		var plate := Cfg.box(parent, Vector3(1.9, 0.5, 0.05), Vector3(wallp.x, y, wallp.z), Color(0.045, 0.05, 0.06))
		plate.rotation.y = ry
		var rim := Cfg.box(parent, Vector3(1.98, 0.58, 0.03), Vector3(wallp.x - n.x * 0.018, y, wallp.z - n.z * 0.018), Color(0.20, 0.22, 0.26))
		rim.rotation.y = ry
		var accent := Cfg.box(parent, Vector3(1.9, 0.045, 0.02), Vector3(wallp.x + n.x * 0.03, y - 0.25, wallp.z + n.z * 0.03), Color(0.92, 0.70, 0.30), false, 0.6)
		accent.rotation.y = ry
		var l := Label3D.new()
		l.text = str(s[0])
		l.font_size = 64
		l.pixel_size = 0.0046
		l.modulate = Color(0.92, 0.95, 1.0)
		l.outline_size = 0
		l.shaded = false
		l.position = Vector3(wallp.x + n.x * 0.034, y, wallp.z + n.z * 0.034)
		l.rotation.y = ry
		parent.add_child(l)

	# --- CHILLBITE posters ---
	_poster(parent, Vector3(13, 2.05, 60.25), Vector2(3.4, 1.5), "CHILLBITE\n100% NATURAL · EXTRA FRESH!", Cfg.C_BRAND_RED)
	_poster(parent, Vector3(10, 2.0, 10.25), Vector2(3.2, 1.4), "EMPLOYEE OF THE MONTH\nMr. SCOOPS", Color(0.35, 0.25, 0.5))
	_poster(parent, Vector3(15, 2.0, 30.25), Vector2(3.0, 1.3), "STORAGE — KEEP COLD", Color(0.2, 0.35, 0.3))
	_poster(parent, Vector3(100, 2.0, 42.7), Vector2(3.4, 1.3), "COOLER\nKEEP THE DOOR CLOSED", Color(0.2, 0.4, 0.5))

	# --- vending machine in the lobby ---
	_vending_machine(parent, cp(8, 27))

	# --- pipes along the hall + pipe room walls ---
	for i in 2:
		var hp := Cfg.cyl(parent, 0.16 - i * 0.06, 0.16 - i * 0.06, 34.0, Vector3(70, 3.15 - i * 0.3, 10.5 - i * 0.08),
			[Color(0.55, 0.4, 0.3), Color(0.4, 0.45, 0.5)][i])
		hp.rotation_degrees = Vector3(0, 0, 90)
	for i in 3:
		var pp := Cfg.cyl(parent, 0.14, 0.14, 18.0, Vector3(80, 3.1 - i * 0.35, 45.3 + i * 0.06),
			[Color(0.9, 0.5, 0.2), Color(0.5, 0.5, 0.55), Color(0.8, 0.3, 0.25)][i])
		pp.rotation_degrees = Vector3(0, 0, 90)

	# --- melted ice-cream puddles ---
	var puds := [[21, 9, 1.4, 0], [30, 12, 1.1, 1], [33, 6, 1.2, 2], [40, 21, 1.5, 0], [7, 18, 1.2, 1], [16, 20, 1.0, 2]]
	var pcols := [Color(0.93, 0.85, 0.78), Color(0.93, 0.62, 0.7), Color(0.45, 0.28, 0.16)]
	for pd in puds:
		var p := cp(int(pd[0]), int(pd[1]))
		puddle_pos.append(Vector3(p.x, 0.0, p.z))
		var pmesh := Cfg.cyl(parent, float(pd[2]), float(pd[2]), 0.02, Vector3(p.x, 0.015, p.z), pcols[int(pd[3])])
		pmesh.material_override = _puddle_mat(pcols[int(pd[3])])

	# --- hazard stripes in front of the machine ---
	for i in 8:
		Cfg.box(parent, Vector3(0.55, 0.02, 0.3), Vector3(64.5 + i * 1.1, 0.012, 19.0),
			Color(1.0, 0.8, 0.1) if i % 2 == 0 else Color(0.08, 0.08, 0.08))

	# --- crates ---
	var crates := [[3, 19, 0.8], [4, 19, 0.55], [2, 19, 0.6], [6, 1, 0.7], [8, 9, 0.6], [34, 4, 0.8]]
	for c in crates:
		var p := cp(int(c[0]), int(c[1]))
		var sz := float(c[2])
		var cn := Cfg.spawn_model("res://assets/models/crate.glb", parent, sz)
		if cn != null:
			cn.position = Vector3(p.x, cn.position.y, p.z)
			cn.rotation.y = float(int(c[0]) * 37 % 7) * 0.12
			Cfg.add_box_collider(parent, Vector3(sz, sz, sz), Vector3(p.x, sz * 0.5, p.z))
		else:
			Cfg.box(parent, Vector3(sz, sz, sz), Vector3(p.x, sz * 0.5, p.z), Color(0.55, 0.42, 0.28), true)

	# --- icicles in the cooler ---
	for ic in [[38, 18], [41, 21], [40, 17], [38, 22], [42, 19]]:
		var p := cp(int(ic[0]), int(ic[1]))
		Cfg.cyl(parent, 0.09, 0.0, 0.5, Vector3(p.x, ceil_h(int(ic[0]), int(ic[1])) - 0.25, p.z), Color(0.75, 0.92, 1.0), 0.3)

	# --- break-room fridge ---
	var fp := cp(8, 4)
	Cfg.box(parent, Vector3(0.9, 1.8, 0.8), Vector3(fp.x, 0.9, fp.z), Color(0.82, 0.86, 0.9), true)
	Cfg.box(parent, Vector3(0.9, 0.1, 0.84), Vector3(fp.x, 1.35, fp.z), Cfg.C_BRAND_RED)

func _vending_machine(parent: Node3D, vp: Vector3) -> void:
	var node := Cfg.spawn_model("res://assets/models/vending_machine.glb", parent, 2.24, true)
	if node != null:
		node.position = Vector3(vp.x, node.position.y, vp.z)
		Cfg.add_box_collider(parent, Vector3(1.26, 2.0, 0.82), Vector3(vp.x, 1.0, vp.z))
		var vl := Label3D.new()
		vl.text = "CHILLBITE"
		vl.font_size = 64
		vl.pixel_size = 0.0034
		vl.modulate = Color(0.62, 0.06, 0.08)
		vl.outline_size = 0
		vl.position = Vector3(vp.x, 1.98, vp.z + 0.44)
		parent.add_child(vl)
		return
	var red: Color = Cfg.C_BRAND_RED
	var dark := Color(0.08, 0.08, 0.09)
	# body + base + top cap (reads as bevels)
	Cfg.box(parent, Vector3(1.2, 1.95, 0.75), Vector3(vp.x, 1.06, vp.z), red, true)
	Cfg.box(parent, Vector3(1.26, 0.12, 0.8), Vector3(vp.x, 0.06, vp.z), dark, true)
	Cfg.box(parent, Vector3(1.26, 0.1, 0.8), Vector3(vp.x, 2.08, vp.z), dark)
	Cfg.box(parent, Vector3(1.08, 0.05, 0.03), Vector3(vp.x, 2.0, vp.z + 0.385), Color(0.55, 0.57, 0.6))
	# lit product window with shelves + products
	Cfg.box(parent, Vector3(0.7, 1.18, 0.03), Vector3(vp.x - 0.18, 1.32, vp.z + 0.375), Color(0.92, 0.88, 0.78), false, 0.55)
	for r in 3:
		var sy := 0.95 + r * 0.36
		Cfg.box(parent, Vector3(0.66, 0.02, 0.05), Vector3(vp.x - 0.18, sy, vp.z + 0.39), Color(0.25, 0.25, 0.27))
		for k in 4:
			var pc2: Color = [Cfg.C_CREAM, Cfg.C_CHOCOLATE, Cfg.C_STRAWBERRY, Cfg.C_MINT][(k + r) % 4]
			Cfg.box(parent, Vector3(0.11, 0.2, 0.05), Vector3(vp.x - 0.48 + k * 0.2, sy + 0.11, vp.z + 0.40), pc2)
	# right control column: panel, display, buttons, coin slot
	Cfg.box(parent, Vector3(0.26, 1.3, 0.04), Vector3(vp.x + 0.42, 1.3, vp.z + 0.385), Color(0.1, 0.1, 0.11))
	Cfg.box(parent, Vector3(0.18, 0.09, 0.02), Vector3(vp.x + 0.42, 1.82, vp.z + 0.405), Color(0.3, 0.85, 0.6), false, 0.9)
	for b in 3:
		Cfg.box(parent, Vector3(0.05, 0.05, 0.02), Vector3(vp.x + 0.34 + b * 0.08, 1.62, vp.z + 0.405), Color(0.85, 0.8, 0.6))
	Cfg.box(parent, Vector3(0.06, 0.12, 0.02), Vector3(vp.x + 0.42, 1.42, vp.z + 0.405), Color(0.02, 0.02, 0.02))
	# pickup flap at the bottom
	Cfg.box(parent, Vector3(0.66, 0.2, 0.05), Vector3(vp.x - 0.18, 0.42, vp.z + 0.38), Color(0.06, 0.06, 0.07))
	# brand sign (plate + print)
	Cfg.box(parent, Vector3(0.98, 0.22, 0.04), Vector3(vp.x, 1.94, vp.z + 0.39), Cfg.C_CREAM, false, 0.4)
	var vl := Label3D.new()
	vl.text = "CHILLBITE"
	vl.font_size = 56
	vl.pixel_size = 0.0036
	vl.modulate = Color(0.62, 0.06, 0.08)
	vl.outline_size = 0
	vl.position = Vector3(vp.x, 1.94, vp.z + 0.42)
	parent.add_child(vl)

func _poster(parent: Node3D, pos: Vector3, size: Vector2, text: String, color: Color) -> void:
	Cfg.box(parent, Vector3(size.x, size.y, 0.08), pos, color, false, 0.15)
	var l := Label3D.new()
	l.text = text
	l.font_size = 44
	l.pixel_size = 0.005
	l.modulate = Color(1, 1, 1)
	l.outline_size = 6
	l.position = pos + Vector3(0, 0, 0.06)
	parent.add_child(l)

# =====================================================================
# v13: heavy factory dressing (every room) — wall props, clutter, chains, pipes, stains
# =====================================================================
func _no_shadow(node) -> void:
	# decorative props skip shadow passes (big fill-rate saving with 10 shadowed spot lights)
	if node == null:
		return
	for c in node.find_children("*", "GeometryInstance3D", true, false):
		(c as GeometryInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

func _decor8(parent: Node3D) -> void:
	var P := "res://assets/models/"
	var rng := RandomNumberGenerator.new()
	rng.seed = 20261226
	var wall_kinds := ["kit_pipes", "kit_panel", "kit_vent", "kit_extinguisher", "kit_lockers", "kit_caution", "kit_pipes", "kit_vent", "kit_panel"]
	var wall_h := {"kit_panel": 1.52, "kit_pipes": 0.0, "kit_extinguisher": 1.42, "kit_lockers": 0.0, "kit_caution": 0.0, "kit_vent": 2.15}
	var n_placed := 0
	for r in ROOMS:
		var zn: String = str(r["n"])
		var x0 := int(r["x0"]); var x1 := int(r["x1"]); var z0 := int(r["z0"]); var z1 := int(r["z1"])
		var cells: Array = []
		for z in range(z0, z1 + 1):
			for x in range(x0, x1 + 1):
				if is_floor(x, z) and zone_at(x, z) == zn:
					cells.append(Vector2i(x, z))
		if cells.is_empty() or zn == "SAFE ROOM":
			continue
		# --- wall dressing on every wall face of the room
		for c in cells:
			for d in [Vector2i(0, -1), Vector2i(0, 1), Vector2i(-1, 0), Vector2i(1, 0)]:
				if is_floor(c.x + d.x, c.y + d.y):
					continue
				if rng.randf() > 0.075:
					continue
				var n := Vector3(float(d.x), 0.0, float(d.y))
				var wp := _wall_origin(c, n)
				var kind: String = wall_kinds[rng.randi() % wall_kinds.size()]
				_no_shadow(Cfg.spawn_prop(P + kind + ".glb", parent, Vector3(wp.x, wp.y + float(wall_h.get(kind, 0.0)), wp.z), _rot_for(n)))
				n_placed += 1
		# --- floor clutter on interior cells only (never blocks doorways)
		for c in cells:
			if not (is_floor(c.x + 1, c.y) and is_floor(c.x - 1, c.y) and is_floor(c.x, c.y + 1) and is_floor(c.x, c.y - 1)):
				continue
			var p := cp(c.x, c.y)
			var roll := rng.randf()
			if roll < 0.05:
				if rng.randf() < 0.5:
					_no_shadow(Cfg.spawn_prop(P + "crate.glb", parent, Vector3(p.x, p.y, p.z), rng.randf() * TAU, rng.randf_range(0.85, 1.15)))
				else:
					_pallet(parent, Vector3(p.x, p.y, p.z), rng.randf() * TAU)
				n_placed += 1
			elif roll < 0.10:
				_no_shadow(Cfg.spawn_prop(P + "barrel.glb", parent, Vector3(p.x, p.y, p.z), rng.randf() * TAU))
				n_placed += 1
			elif roll < 0.13:
				_no_shadow(Cfg.spawn_prop(P + "cone_sign.glb", parent, Vector3(p.x, p.y, p.z), rng.randf() * TAU))
				n_placed += 1
			elif roll < 0.24:
				var sc := Cfg.cyl(parent, rng.randf_range(0.45, 1.15), rng.randf_range(0.45, 1.15), 0.012, Vector3(p.x, p.y + 0.006, p.z), Color(0.05, 0.045, 0.04))
				sc.material_override = Cfg.mat(Color(0.055, 0.048, 0.04), 0.25)
				n_placed += 1
			elif roll < 0.30:
				_workbench(parent, Vector3(p.x, p.y, p.z), rng.randf() * TAU)
				n_placed += 1
		# --- ceiling chains + hooks in the bigger rooms
		if cells.size() > 24:
			for k in int(cells.size() / 26):
				var c2: Vector2i = cells[rng.randi() % cells.size()]
				_ceiling_chain(parent, c2, rng.randf_range(1.4, 4.2))
				n_placed += 1
		# --- corner downpipes (floor to ceiling)
		for c in cells:
			var wall_n := is_floor(c.x, c.y - 1)
			var wall_s := is_floor(c.x, c.y + 1)
			var wall_w := is_floor(c.x - 1, c.y)
			var wall_e := is_floor(c.x + 1, c.y)
			var corner := Vector3.ZERO
			if (not wall_n) and (not wall_w):
				corner = Vector3(-1, 0, -1)
			elif (not wall_n) and (not wall_e):
				corner = Vector3(1, 0, -1)
			elif (not wall_s) and (not wall_w):
				corner = Vector3(-1, 0, 1)
			elif (not wall_s) and (not wall_e):
				corner = Vector3(1, 0, 1)
			if corner == Vector3.ZERO or rng.randf() > 0.22:
				continue
			var p3 := cp(c.x, c.y) + corner * (Cfg.CELL * 0.5 - 0.34)
			var top: float = ceil_h(c.x, c.y)
			var hgt: float = top - p3.y
			if hgt > 1.0:
				Cfg.cyl(parent, 0.075, 0.075, hgt, Vector3(p3.x, p3.y + hgt * 0.5, p3.z), Color(0.23, 0.17, 0.12))
				n_placed += 1
	print("[world] decor8 placed ", n_placed, " extra props")

func _pallet(parent: Node3D, pos: Vector3, yaw: float) -> void:
	var root := Node3D.new()
	root.position = pos
	root.rotation.y = yaw
	parent.add_child(root)
	var wood := Color(0.42, 0.31, 0.19)
	for i in 5:
		Cfg.box(root, Vector3(1.1, 0.03, 0.14), Vector3(0, 0.16, -0.45 + i * 0.225), wood)
	for i in 3:
		Cfg.box(root, Vector3(1.1, 0.09, 0.10), Vector3(0, 0.05, -0.42 + i * 0.42), Color(0.34, 0.25, 0.15))

func _workbench(parent: Node3D, pos: Vector3, yaw: float) -> void:
	var root := Node3D.new()
	root.position = pos
	root.rotation.y = yaw
	parent.add_child(root)
	Cfg.box(root, Vector3(1.5, 0.07, 0.65), Vector3(0, 0.86, 0), Color(0.30, 0.32, 0.35))
	for dx in [-0.68, 0.68]:
		for dz in [-0.27, 0.27]:
			Cfg.box(root, Vector3(0.06, 0.84, 0.06), Vector3(dx, 0.42, dz), Color(0.16, 0.17, 0.19))
	Cfg.box(root, Vector3(1.4, 0.04, 0.55), Vector3(0, 0.35, 0), Color(0.22, 0.24, 0.27))
	Cfg.box(root, Vector3(0.42, 0.2, 0.24), Vector3(0.35, 1.0, 0.05), Cfg.C_BRAND_RED)
	Cfg.box(root, Vector3(0.16, 0.22, 0.16), Vector3(-0.5, 1.0, 0.05), Color(0.2, 0.21, 0.24))

func _ceiling_chain(parent: Node3D, cell: Vector2i, drop: float) -> void:
	var p := cp(cell.x, cell.y)
	var top: float = ceil_h(cell.x, cell.y)
	Cfg.cyl(parent, 0.022, 0.022, drop, Vector3(p.x, top - drop * 0.5 - 0.1, p.z), Color(0.30, 0.29, 0.27))
	Cfg.box(parent, Vector3(0.18, 0.05, 0.05), Vector3(p.x, top - drop - 0.1, p.z), Color(0.34, 0.33, 0.30))
	Cfg.box(parent, Vector3(0.05, 0.16, 0.05), Vector3(p.x + 0.07, top - drop - 0.19, p.z), Color(0.34, 0.33, 0.30))
	Cfg.cyl(parent, 0.10, 0.10, 0.05, Vector3(p.x, top - 0.1, p.z), Color(0.26, 0.26, 0.25))

# =====================================================================
# v17: factory windows looking out to a night sky (night shader + frame + moonlight spill)
# =====================================================================
const NIGHT_SHADER_CODE := ""

func _build_windows(parent: Node3D) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 1707
	var sh := ShaderMaterial.new()
	sh.shader = load("res://shaders/night_sky.gdshader")
	var frame_c := Color(0.10, 0.105, 0.12)
	var mull_c := Color(0.07, 0.075, 0.085)
	var count := 0
	for z in GH:
		for x in GW:
			if not is_floor(x, z):
				continue
			for d in [Vector2i(0, -1), Vector2i(0, 1), Vector2i(-1, 0), Vector2i(1, 0)]:
				var n1 := Vector2i(x + d.x, z + d.y)
				if is_floor(n1.x, n1.y):
					continue
				if is_floor(n1.x + d.x, n1.y + d.y):
					continue        # void is only 1 cell deep -> inner gap, not an outer wall
				if rng.randf() > 0.11:
					continue
				if zone_at(x, z) == "SAFE ROOM" or zone_at(x, z) == "CORRIDOR":
					continue
				_mk_window(parent, Vector2i(x, z), d, sh, frame_c, mull_c, rng)
				count += 1
	print("[world] windows placed: ", count)

func _mk_window(parent: Node3D, c: Vector2i, d: Vector2i, sh: ShaderMaterial, frame_c: Color, mull_c: Color, rng: RandomNumberGenerator) -> void:
	var n := Vector3(float(d.x), 0.0, float(d.y))                 # outward normal (toward the outside)
	var wall := cp(c.x, c.y) + n * (Cfg.CELL * 0.5)                # point on the wall plane, floor level
	var inward := -n
	var yaw := atan2(inward.x, inward.z)                           # quad normal (+Z) faces into the room
	var wy: float = float(rng.randi_range(0, 2)) * 0.0 + 1.62      # window centre height
	var ww := 1.5
	var wh := 1.25
	var root := Node3D.new()
	root.position = Vector3(wall.x, wy, wall.z)
	root.rotation.y = yaw
	parent.add_child(root)
	# night view quad (slightly inside the wall)
	var q := QuadMesh.new()
	q.size = Vector2(ww, wh)
	var mi := MeshInstance3D.new()
	mi.mesh = q
	mi.material_override = sh
	mi.position = Vector3(0.0, 0.0, 0.04)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(mi)
	# frame: top, bottom (sill), left, right + mullions
	Cfg.box(root, Vector3(ww + 0.18, 0.10, 0.22), Vector3(0.0, wh * 0.5 + 0.05, 0.02), frame_c)
	Cfg.box(root, Vector3(ww + 0.30, 0.12, 0.30), Vector3(0.0, -wh * 0.5 - 0.06, 0.05), frame_c)
	Cfg.box(root, Vector3(0.10, wh + 0.06, 0.22), Vector3(-ww * 0.5 - 0.05, 0.0, 0.02), frame_c)
	Cfg.box(root, Vector3(0.10, wh + 0.06, 0.22), Vector3(ww * 0.5 + 0.05, 0.0, 0.02), frame_c)
	Cfg.box(root, Vector3(0.045, wh, 0.06), Vector3(0.0, 0.0, 0.05), mull_c)
	Cfg.box(root, Vector3(ww, 0.045, 0.06), Vector3(0.0, 0.16, 0.05), mull_c)


func _decor_fb(parent: Node3D) -> void:
	_decor_v24(parent)
	# v20 (FROSTBITE map): hand-placed dressing following the FROSTBITE design drawings
	var P := "res://assets/models/"
	# ---------- FILLING HALL: conveyor lines of tubs + filler heads + reject bin
	for li in [[16, 11, Color(0.95, 0.62, 0.70)], [16, 13, Color(0.74, 0.90, 0.80)]]:
		var c0 := cp(int(li[0]), int(li[1]))
		for k in 14:
			Cfg.cyl(parent, 0.085, 0.065, 0.16, Vector3(c0.x - 3.9 + float(k) * 0.6, 1.03, c0.z), li[2])
		for sgn in [-1.0, 1.0]:
			Cfg.box(parent, Vector3(1.1, 1.7, 1.3), Vector3(c0.x + sgn * 4.6, 0.85, c0.z), Color(0.40, 0.43, 0.48), true)
			Cfg.cyl(parent, 0.12, 0.12, 0.12, Vector3(c0.x + sgn * 4.6, 1.78, c0.z), Color(1.0, 0.72, 0.3), 1.6)
	Cfg.box(parent, Vector3(1.4, 0.9, 1.2), cp(14, 14) + Vector3(0.0, 0.45, 0.0), Color(0.36, 0.33, 0.30), true)   # reject bin
	# ---------- MIXING BAY: overhead pipes + catwalk over the vats
	var a := cp(13, 8)
	var b := cp(16, 9)
	var pipe := Cfg.cyl(parent, 0.16, 0.16, 8.5, Vector3((a.x + b.x) * 0.5, 4.4, a.z - 0.4), Color(0.45, 0.47, 0.50))
	pipe.rotation_degrees = Vector3(0, 0, 90)
	var pipe2 := Cfg.cyl(parent, 0.11, 0.11, 6.0, Vector3(a.x + 1.2, 3.6, (a.z + b.z) * 0.5), Color(0.52, 0.42, 0.30))
	pipe2.rotation_degrees = Vector3(90, 0, 0)
	for vx in [a, b]:
		Cfg.cyl(parent, 0.5, 0.7, 0.9, Vector3(vx.x, 3.3, vx.z), Color(0.34, 0.36, 0.40))
	# ---------- CATWALK: raised steel platform + rail posts
	var cw := cp(19, 9)
	Cfg.box(parent, Vector3(7.0, 0.14, 4.4), Vector3(cw.x, 2.7, cw.z), Color(0.34, 0.36, 0.40), true)
	for k in 7:
		Cfg.cyl(parent, 0.05, 0.05, 1.0, Vector3(cw.x - 3.3 + float(k), 3.27, cw.z - 2.1), Color(0.6, 0.62, 0.66))
	# ---------- BRANDED TUB STACKS: pyramids of ice-cream tubs (cols 10-11, rows 13-14)
	for q in 6:
		var sp := cp(10 + (q % 2), 13 + (q / 3))
		for k in 4:
			Cfg.cyl(parent, 0.2, 0.2, 0.28, sp + Vector3(-0.55 + 0.55 * (k % 2), 0.2 + 0.3 * (k / 2), -0.5 + 0.6 * (k / 3) + 0.2 * (q % 3)), Color(0.92, 0.80, 0.62))
	# ---------- STAFF ENTRY: lockers + benches
	var se := cp(10, 15)
	Cfg.spawn_prop(P + "kit_lockers.glb", parent, Vector3(se.x + 0.4, 0.0, se.z + 1.05), PI, 1.0)
	Cfg.box(parent, Vector3(2.4, 0.45, 0.5), Vector3(se.x + 2.6, 0.225, se.z + 1.0), Color(0.42, 0.36, 0.30), true)
	Cfg.spawn_prop(P + "vending_machine.glb", parent, Vector3(se.x - 0.9, 0.0, se.z + 0.95), 0.0, 1.0)
	# ---------- QC LAB: bench + monitor wall + glass partition
	var qc := cp(19, 14)
	Cfg.box(parent, Vector3(3.6, 0.9, 0.8), Vector3(qc.x, 0.45, qc.z - 0.6), Color(0.62, 0.66, 0.62), true)
	for k in 4:
		Cfg.box(parent, Vector3(0.5, 0.36, 0.06), Vector3(qc.x - 1.2 + float(k) * 0.8, 1.05, qc.z - 0.2), Color(0.35, 0.6, 0.52), false)
	for k in 5:
		Cfg.cyl(parent, 0.07, 0.05, 0.14, Vector3(qc.x - 1.1 + float(k) * 0.55, 1.0, qc.z - 0.75), Color(0.95, 0.85, 0.7))
	# ---------- FREEZER: frost racks (A-B), mascot statues row, return trough, ice sheen
	for rx in [26, 28]:
		for sgn in [-1.0, 1.0]:
			Cfg.cyl(parent, 0.06, 0.06, 2.4, Vector3(cp(rx, 10).x + sgn * 0.8, 1.2, cp(rx, 10).z - 1.6), Color(0.70, 0.80, 0.86))
			Cfg.cyl(parent, 0.06, 0.06, 2.4, Vector3(cp(rx, 10).x + sgn * 0.8, 1.2, cp(rx, 10).z + 1.6), Color(0.70, 0.80, 0.86))
		for h in 3:
			Cfg.box(parent, Vector3(1.8, 0.08, 3.4), Vector3(cp(rx, 10).x, 0.6 + 0.7 * float(h), cp(rx, 10).z), Color(0.66, 0.78, 0.86), false)
	for st in [[26, 12, Color(0.74, 0.88, 0.94)], [27, 12, Color(0.92, 0.80, 0.86)], [28, 12, Color(0.84, 0.92, 0.82)]]:
		var stp := cp(int(st[0]), int(st[1]))
		Cfg.cyl(parent, 0.5, 0.62, 0.5, stp + Vector3(0, 0.25, 0), st[2])
		Cfg.cyl(parent, 0.36, 0.5, 1.25, stp + Vector3(0, 1.1, 0), st[2])
		Cfg.cyl(parent, 0.46, 0.30, 0.55, stp + Vector3(0, 2.0, 0), st[2])
		Cfg.cyl(parent, 0.12, 0.12, 0.16, stp + Vector3(0, 2.36, 0), Color(0.7, 0.12, 0.16))
	Cfg.box(parent, Vector3(4.4, 0.5, 0.8), cp(28, 14) + Vector3(0, 0.25, -0.4), Color(0.62, 0.72, 0.78), true)   # return trough
	Cfg.box(parent, Vector3(9.0, 0.03, 6.0), cp(29, 12) + Vector3(0, 0.02, 0), Color(0.86, 0.94, 1.0), false)      # ice sheen
	Cfg.spawn_prop(P + "kit_lockers.glb", parent, cp(25, 14) + Vector3(0.0, 0.0, -1.0), 0.0, 1.0)
	# ---------- BLAST CELL B-01: frosted door frame
	var bc := cp(31, 9)
	Cfg.box(parent, Vector3(0.25, 2.6, 0.25), Vector3(bc.x - 1.8, 1.3, bc.z + 1.2), Color(0.80, 0.88, 0.94), false)
	Cfg.box(parent, Vector3(0.25, 2.6, 0.25), Vector3(bc.x + 1.8, 1.3, bc.z + 1.2), Color(0.80, 0.88, 0.94), false)
	Cfg.box(parent, Vector3(3.9, 0.3, 0.3), Vector3(bc.x, 2.6, bc.z + 1.2), Color(0.80, 0.88, 0.94), false)
	for k in 6:
		Cfg.cyl(parent, 0.03, 0.0, 0.4, Vector3(bc.x - 1.5 + float(k) * 0.6, 2.3, bc.z + 1.25), Color(0.85, 0.95, 1.0))
	# ---------- OFFICE (mezzanine): filing cabinets, safe, monitors, posters, kitchenette
	var of := cp(11, 5)
	for k in 6:
		Cfg.box(parent, Vector3(0.55, 1.3, 0.6), Vector3(of.x - 2.6 + float(k) * 0.62, 0.65 + 0.8, of.z + 1.3), Color(0.46, 0.48, 0.42), true)
	Cfg.box(parent, Vector3(0.9, 0.9, 0.8), cp(14, 5) + Vector3(0.6, 0.45 + 0.8, 0.4), Color(0.30, 0.32, 0.34), true)   # safe
	for k in 3:
		Cfg.box(parent, Vector3(0.7, 0.45, 0.06), cp(13, 2) + Vector3(-0.9 + float(k) * 0.9, 2.4, 1.1), Color(0.3, 0.62, 0.5), false)
	for k in 4:
		Cfg.box(parent, Vector3(0.5, 0.7, 0.04), cp(11, 2) + Vector3(-1.5 + float(k) * 1.0, 0.8 + 1.5, 1.25), Color(0.78, 0.42, 0.38) if k % 2 else Color(0.86, 0.78, 0.5), false)
	Cfg.box(parent, Vector3(2.2, 0.9, 0.7), cp(10, 3) + Vector3(0.5, 0.45, -0.3), Color(0.55, 0.55, 0.50), true)    # kitchenette
	# ---------- BASEMENT: pipe maze, machine graveyard, mascot archive cases, recipe room
	for row in [18, 20]:
		var pl := Cfg.cyl(parent, 0.14, 0.14, 14.0, Vector3(cp(18, row).x, 2.6 + 0.5 * (row % 2), cp(18, row).z + 1.0), Color(0.42, 0.30, 0.22))
		pl.rotation_degrees = Vector3(0, 0, 90)
	for k in 5:
		Cfg.cyl(parent, 0.1, 0.1, 3.2, cp(14 + k, 19) + Vector3(0.0, 1.6, 0.0), Color(0.40, 0.28, 0.22))
	for gm in [[15, 18], [19, 20], [20, 21], [17, 18]]:
		Cfg.box(parent, Vector3(1.2, 1.0, 1.0), cp(int(gm[0]), int(gm[1])) + Vector3(0.3, 0.5, 0.2), Color(0.26, 0.26, 0.28), true)
	for k in 3:
		var ac := cp(15 + k, 22)
		Cfg.box(parent, Vector3(1.3, 2.0, 0.9), ac + Vector3(0, 1.0, -0.3), Color(0.78, 0.82, 0.84), false)
		Cfg.cyl(parent, 0.26, 0.34, 0.6, ac + Vector3(0, 0.45, -0.3), Color(0.86, 0.78, 0.66))
		Cfg.cyl(parent, 0.3, 0.24, 1.0, ac + Vector3(0, 1.2, -0.3), Color(0.86, 0.78, 0.66))
	Cfg.box(parent, Vector3(2.6, 0.85, 1.1), cp(20, 22) + Vector3(0.3, 0.42, 0.0), Color(0.44, 0.36, 0.26), true)   # recipe table
	for k in 4:
		Cfg.box(parent, Vector3(0.32, 0.1, 0.42), cp(20, 22) + Vector3(-0.6 + float(k) * 0.5, 0.92, 0.1 * (k % 2)), Color(0.62, 0.52, 0.36), false)
	var crank := Cfg.cyl(parent, 0.42, 0.42, 0.12, cp(23, 22) + Vector3(-1.0, 1.5, 0.0), Color(0.85, 0.7, 0.3), 0.6)
	crank.rotation_degrees = Vector3(0, 0, 90)
	Cfg.cyl(parent, 0.06, 0.06, 3.0, cp(23, 21) + Vector3(-1.0, 1.5, 0.0), Color(0.35, 0.35, 0.38))
	# ---------- ENTRY corridor: crates + a locker
	Cfg.spawn_prop(P + "crate.glb", parent, cp(9, 11) + Vector3(0.7, 0.0, -0.6), 0.4, 0.9)
	Cfg.spawn_prop(P + "barrel.glb", parent, cp(8, 11) + Vector3(-0.7, 0.0, 0.6), 0.0, 1.0)
	Cfg.spawn_prop(P + "kit_vent.glb", parent, cp(9, 11) + Vector3(1.0, 2.6, 0.0), PI * 0.5, 1.0)

func _decor_v24(parent: Node3D) -> void:
	# v24 art pass phase C: kit prop dressing (clustered, varied rotation +-15 deg / scale +-10 %), plus moonlight
	var P := "res://assets/models/"
	var rng := RandomNumberGenerator.new()
	rng.seed = 2401
	# --- filling hall: ceiling cable trays + ducts + beams (top layer)
	Cfg.spawn_prop(P + "kit_cable_tray.glb", parent, Vector3(cp(16, 10).x, 7.1, cp(16, 10).z - 1.4), PI * 0.5, 1.0)
	Cfg.spawn_prop(P + "kit_cable_tray.glb", parent, Vector3(cp(16, 10).x, 7.1, cp(16, 10).z + 1.4), PI * 0.5, 1.0)
	Cfg.spawn_prop(P + "kit_duct.glb", parent, Vector3(cp(15, 8).x, 6.4, cp(15, 8).z - 0.4), PI * 0.5, 1.0)
	Cfg.spawn_prop(P + "kit_duct_grille.glb", parent, Vector3(cp(19, 15).x + 0.4, 3.1, cp(19, 15).z + 1.15), 0.0, 1.0)
	Cfg.spawn_prop(P + "kit_beam.glb", parent, Vector3(cp(16, 12).x, 8.7, cp(16, 12).z), 0.0, 1.0)
	Cfg.spawn_prop(P + "kit_hanging_chain.glb", parent, Vector3(cp(19, 12).x + 0.8, 6.4, cp(19, 12).z - 0.6), 0.4, 1.0)
	# --- conveyor segments feeding the two lines (kills the "evenly spaced" look, broken cups handled by _decor_fb)
	Cfg.spawn_prop(P + "kit_conveyor.glb", parent, cp(12, 11) + Vector3(0, 0, 0), 0.0, 1.0)
	Cfg.spawn_prop(P + "kit_conveyor.glb", parent, cp(12, 13) + Vector3(0, 0, 0), 0.0, 1.0)
	# --- control cabinets + toolbox + clipboard + gauge (waist-height layer)
	Cfg.spawn_prop(P + "kit_control_cabinet.glb", parent, cp(15, 12) + Vector3(0.9, 0, 0.0), -PI * 0.5, 1.0)
	Cfg.spawn_prop(P + "kit_control_cabinet.glb", parent, cp(20, 15) + Vector3(-0.9, 0, 0.0), PI * 0.5, 0.95)
	Cfg.spawn_prop(P + "kit_toolbox.glb", parent, cp(14, 12) + Vector3(-0.4, 0, 0.75), 0.25, 1.0)
	Cfg.spawn_prop(P + "kit_clipboard.glb", parent, cp(19, 14) + Vector3(0.2, 0.95, -0.65), PI, 1.0)
	Cfg.spawn_prop(P + "kit_gauge.glb", parent, cp(22, 18) + Vector3(-0.6, 1.4, 1.15), 0.0, 1.0)
	# --- pallet + small crates cluster (floor clutter)
	var pc := cp(10, 13)
	Cfg.spawn_prop(P + "kit_pallet.glb", parent, pc + Vector3(0.1, 0.0, 0.9), 0.2, 1.0)
	Cfg.spawn_prop(P + "kit_crate_small.glb", parent, pc + Vector3(0.15, 0.12, 0.85), 0.3, 0.95)
	Cfg.spawn_prop(P + "kit_crate_small.glb", parent, pc + Vector3(-0.45, 0.62, 0.8), -0.2, 0.9)
	# --- staff entry / break: mop bucket, bottles, bin, wet floor sign
	Cfg.spawn_prop(P + "kit_mop_bucket.glb", parent, cp(10, 15) + Vector3(0.5, 0.0, -0.7), 0.6, 1.0)
	Cfg.spawn_prop(P + "kit_bottle_cluster.glb", parent, cp(11, 12) + Vector3(0.75, 0.86, 0.55), 0.4, 1.0)
	Cfg.spawn_prop(P + "kit_bin.glb", parent, cp(20, 13) + Vector3(-0.8, 0.0, -0.7), 0.0, 1.0)
	Cfg.spawn_prop(P + "kit_wet_floor_sign.glb", parent, cp(16, 14) + Vector3(-1.0, 0.0, 0.2), 0.35, 1.0)
	# --- traffic cones, floor drains, posters, clock, cage lamps, beacons
	for c in [[17, 10, 0.2], [20, 14, 1.1], [17, 17, 0.7]]:
		Cfg.spawn_prop(P + "kit_traffic_cone.glb", parent, cp(int(c[0]), int(c[1])) + Vector3(rng.randf_range(-0.5, 0.5), 0, rng.randf_range(-0.5, 0.5)), float(c[2]), 1.0)
	for d in [[18, 13], [27, 12], [16, 20]]:
		Cfg.spawn_prop(P + "kit_floor_drain.glb", parent, cp(int(d[0]), int(d[1])) + Vector3(0.3, 0.005, 0.2), 0.0, 1.0)
	Cfg.spawn_prop(P + "kit_poster.glb", parent, cp(19, 14) + Vector3(-1.1, 1.5, 1.28), PI, 1.0)
	Cfg.spawn_prop(P + "kit_poster.glb", parent, cp(10, 15) + Vector3(-0.2, 1.3, 1.28), PI, 0.9)
	Cfg.spawn_prop(P + "kit_poster.glb", parent, cp(11, 3) + Vector3(1.2, 1.4, 1.28), PI, 1.0)
	Cfg.spawn_prop(P + "kit_wall_clock.glb", parent, cp(13, 2) + Vector3(0.0, 2.3, 1.25), PI, 1.0)
	Cfg.spawn_prop(P + "kit_cage_lamp.glb", parent, cp(16, 19) + Vector3(0.0, 3.2, 0.0), 0.0, 1.0)
	Cfg.spawn_prop(P + "kit_cage_lamp.glb", parent, cp(21, 22) + Vector3(0.0, 2.6, 0.0), 0.0, 1.0)
	Cfg.spawn_prop(P + "kit_beacon.glb", parent, cp(18, 10) + Vector3(0.0, 4.2, 0.0), 0.0, 1.0)
	Cfg.spawn_prop(P + "kit_beacon.glb", parent, cp(15, 17) + Vector3(0.0, 3.0, 0.0), 0.0, 1.0)
	# --- freezer: ice blocks in a cluster + hanging chains
	for ib in [[26, 13, 0.3], [29, 11, -0.4], [30, 10, 0.9]]:
		Cfg.spawn_prop(P + "kit_ice_block.glb", parent, cp(int(ib[0]), int(ib[1])) + Vector3(rng.randf_range(-0.4, 0.4), 0, rng.randf_range(-0.4, 0.4)), float(ib[2]), 1.0)
	Cfg.spawn_prop(P + "kit_hanging_chain.glb", parent, cp(31, 12) + Vector3(0.4, 4.6, 0.3), 0.0, 1.1)
	# --- valve wheels on the vats, pipe elbows in the boiler room
	Cfg.spawn_prop(P + "kit_valve_wheel.glb", parent, cp(13, 8) + Vector3(1.15, 1.5, 0.0), 0.0, 1.0)
	Cfg.spawn_prop(P + "kit_valve_wheel.glb", parent, cp(16, 9) + Vector3(-1.05, 1.3, 0.3), 0.5, 0.9)
	Cfg.spawn_prop(P + "kit_pipe_elbow.glb", parent, cp(22, 19) + Vector3(0.0, 1.1, 0.0), 0.0, 1.1)
	Cfg.spawn_prop(P + "kit_pipe_elbow.glb", parent, cp(21, 17) + Vector3(0.0, 2.2, 0.0), PI, 1.0)
	# --- moonlight through the tall windows (directional, shadows only on High via apply_graphics)
	if moonlight == null:
		moonlight = DirectionalLight3D.new()
		moonlight.light_color = Color(0.55, 0.68, 1.0)
		moonlight.light_energy = 0.25
		moonlight.light_specular = 0.25
		moonlight.rotation_degrees = Vector3(-40.0, 32.0, 0.0)
		moonlight.shadow_enabled = false
		parent.add_child(moonlight)
