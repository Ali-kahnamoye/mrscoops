extends RefCounted
## Procedural 3D hero models matching the character reference sheets.

func build(id: String) -> Node3D:
	var r := Node3D.new()
	var skin := Color(0.93, 0.79, 0.66)
	var boots := Color(0.36, 0.26, 0.18)
	var pants_col := Color(0.2, 0.22, 0.26)
	match id:
		"volt":
			pants_col = Color(0.21, 0.23, 0.27)
		"cryo":
			pants_col = Color(0.18, 0.20, 0.25)
		"echo":
			pants_col = Color(0.40, 0.38, 0.28)
		"cocoa":
			pants_col = Color(0.45, 0.40, 0.30)

	# legs + boots (shared)
	for sx in [-1.0, 1.0]:
		Cfg.box(r, Vector3(0.16, 0.5, 0.18), Vector3(0.11 * sx, 0.63, 0), pants_col)
		Cfg.box(r, Vector3(0.18, 0.2, 0.28), Vector3(0.11 * sx, 0.1, 0.03), boots)

	match id:
		"volt":
			# Volt-Tech: dark jumpsuit, orange chest panel + cuffs, visor helmet
			Cfg.box(r, Vector3(0.42, 0.55, 0.24), Vector3(0, 1.12, 0), Color(0.22, 0.24, 0.28))
			Cfg.box(r, Vector3(0.44, 0.16, 0.26), Vector3(0, 1.33, 0), Color(1.0, 0.55, 0.15), false, 0.18)
			Cfg.box(r, Vector3(0.43, 0.06, 0.25), Vector3(0, 1.0, 0), Color(1.0, 0.55, 0.15), false, 0.1)
			for sx in [-1.0, 1.0]:
				Cfg.box(r, Vector3(0.12, 0.5, 0.14), Vector3(0.28 * sx, 1.12, 0), Color(0.22, 0.24, 0.28))
				Cfg.box(r, Vector3(0.13, 0.12, 0.15), Vector3(0.28 * sx, 0.93, 0), Color(1.0, 0.55, 0.15), false, 0.12)
				Cfg.sphere(r, 0.06, Vector3(0.28 * sx, 0.8, 0.02), Color(0.15, 0.15, 0.17))
			Cfg.sphere(r, 0.21, Vector3(0, 1.6, 0), Color(0.13, 0.14, 0.16))
			Cfg.box(r, Vector3(0.26, 0.09, 0.05), Vector3(0, 1.62, 0.19), Color(0.35, 0.8, 1.0), false, 0.7)
		"cryo":
			# Cryo-Seer: blue-grey greatcoat, cream shearling collar, dark hair
			Cfg.box(r, Vector3(0.46, 0.72, 0.30), Vector3(0, 1.05, 0), Color(0.35, 0.45, 0.55))
			Cfg.cyl(r, 0.24, 0.28, 0.13, Vector3(0, 1.47, 0), Color(0.90, 0.88, 0.80))
			Cfg.box(r, Vector3(0.30, 0.1, 0.28), Vector3(0, 1.5, 0), Color(0.16, 0.17, 0.2))
			for sx in [-1.0, 1.0]:
				Cfg.box(r, Vector3(0.12, 0.55, 0.16), Vector3(0.29 * sx, 1.05, 0), Color(0.35, 0.45, 0.55))
				Cfg.sphere(r, 0.06, Vector3(0.29 * sx, 0.76, 0.02), Color(0.2, 0.2, 0.22))
			Cfg.sphere(r, 0.2, Vector3(0, 1.64, 0), skin)
			Cfg.sphere(r, 0.19, Vector3(0, 1.7, -0.04), Color(0.15, 0.12, 0.1))
			# blue vials on the belt + brass lantern
			Cfg.cyl(r, 0.035, 0.035, 0.14, Vector3(0.2, 1.0, 0.14), Color(0.45, 0.8, 1.0), 0.6)
			Cfg.cyl(r, 0.05, 0.05, 0.16, Vector3(-0.22, 1.0, 0.12), Color(0.8, 0.6, 0.25), 0.3)
		"echo":
			# Echo-Scout: khaki shirt, olive vest, helmet with twin horn speakers, brass bells
			Cfg.box(r, Vector3(0.42, 0.55, 0.24), Vector3(0, 1.12, 0), Color(0.72, 0.68, 0.5))
			Cfg.box(r, Vector3(0.44, 0.38, 0.27), Vector3(0, 1.2, 0), Color(0.45, 0.45, 0.3))
			for sx in [-1.0, 1.0]:
				Cfg.box(r, Vector3(0.12, 0.5, 0.14), Vector3(0.28 * sx, 1.12, 0), Color(0.72, 0.68, 0.5))
				Cfg.sphere(r, 0.06, Vector3(0.28 * sx, 0.8, 0.02), Color(0.3, 0.28, 0.25))
				var horn := Cfg.cyl(r, 0.0, 0.1, 0.26, Vector3(0.30 * sx, 1.62, 0), Color(0.55, 0.55, 0.58))
				horn.rotation_degrees = Vector3(0, 0, -90 * sx)
			Cfg.sphere(r, 0.2, Vector3(0, 1.6, 0), skin)
			Cfg.sphere(r, 0.19, Vector3(0, 1.66, -0.03), Color(0.16, 0.13, 0.1))
			Cfg.sphere(r, 0.045, Vector3(0.17, 1.0, 0.14), Cfg.C_GOLD, 0.3)
			Cfg.sphere(r, 0.045, Vector3(-0.17, 1.0, 0.14), Cfg.C_GOLD, 0.3)
		"cocoa":
			# Cocoa-Medic: cream tunic + maroon-trim apron, cap, copper tank on back
			Cfg.box(r, Vector3(0.42, 0.58, 0.24), Vector3(0, 1.12, 0), Color(0.93, 0.88, 0.78))
			Cfg.box(r, Vector3(0.30, 0.52, 0.05), Vector3(0, 1.02, 0.14), Color(0.96, 0.93, 0.85))
			Cfg.box(r, Vector3(0.30, 0.06, 0.06), Vector3(0, 0.77, 0.14), Color(0.55, 0.18, 0.22), false, 0.1)
			Cfg.box(r, Vector3(0.12, 0.12, 0.04), Vector3(0, 1.26, 0.15), Color(0.85, 0.2, 0.2), false, 0.2)
			for sx in [-1.0, 1.0]:
				Cfg.box(r, Vector3(0.12, 0.32, 0.14), Vector3(0.28 * sx, 1.2, 0), Color(0.93, 0.88, 0.78))
				Cfg.box(r, Vector3(0.1, 0.24, 0.12), Vector3(0.28 * sx, 0.92, 0), skin)
				Cfg.sphere(r, 0.055, Vector3(0.28 * sx, 0.78, 0.02), Color(0.35, 0.28, 0.22))
			Cfg.sphere(r, 0.2, Vector3(0, 1.62, 0), skin)
			Cfg.cyl(r, 0.19, 0.22, 0.13, Vector3(0, 1.79, 0), Color(0.95, 0.92, 0.85))
			Cfg.box(r, Vector3(0.3, 0.03, 0.13), Vector3(0, 1.74, 0.15), Color(0.95, 0.92, 0.85))
			Cfg.cyl(r, 0.12, 0.12, 0.42, Vector3(0, 1.2, -0.22), Color(0.72, 0.45, 0.25))
	return r
