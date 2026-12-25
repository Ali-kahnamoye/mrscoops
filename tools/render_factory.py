"""render_factory.py — old-factory diorama render (Blender 5.3 headless).

Builds a 16 x 10 x 6.4 m factory hall from the game's kit GLBs (assets/models/*.glb) plus
procedural floor/walls, adds pipes, ducts, hanging lamps with volumetric shafts, shelves,
crates, barrels, pallets, workbenches, wet-floor patches and fog, then renders 1280x720.

Run:
  blender.exe -b -P render_factory.py -- --out G:/mrscoops-v12/out/factory_render.png --samples 24
"""
import bpy, bmesh, sys, math, os, random, argparse
from mathutils import Vector

argv = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
ap = argparse.ArgumentParser()
ap.add_argument("--out", default="factory_render.png")
ap.add_argument("--blend", default="")
ap.add_argument("--samples", type=int, default=24)
ap.add_argument("--models", default="G:/mrscoops-v12/project/assets/models")
ap.add_argument("--res", type=int, nargs=2, default=[1280, 720])
args = ap.parse_args(argv)
random.seed(11)

bpy.ops.wm.read_factory_settings(use_empty=True)
sc = bpy.context.scene
sc.unit_settings.system = 'METRIC'
sc.render.engine = 'CYCLES'
sc.cycles.samples = args.samples
sc.cycles.use_denoising = True
sc.cycles.max_bounces = 4
sc.cycles.volume_bounces = 1
sc.render.resolution_x, sc.render.resolution_y = args.res[0], args.res[1]
sc.render.film_transparent = False
sc.view_settings.exposure = 0.85

COL = sc.collection
W, D, H = 16.0, 26.0, 6.4   # hall width (x), depth (y), ceiling height


def mat(name, base, rough=0.7, metal=0.0, emit=None, emit_str=0.0, noise_scale=0.0, noise_amt=0.0):
    m = bpy.data.materials.new(name); m.use_nodes = True
    nt = m.node_tree; bsdf = nt.nodes.get("Principled BSDF")
    bsdf.inputs["Base Color"].default_value = (*base, 1)
    bsdf.inputs["Roughness"].default_value = rough
    bsdf.inputs["Metallic"].default_value = metal
    if emit is not None:
        bsdf.inputs["Emission Color"].default_value = (*emit, 1)
        bsdf.inputs["Emission Strength"].default_value = emit_str
    if noise_amt > 0:
        tex = nt.nodes.new("ShaderNodeTexNoise"); tex.inputs["Scale"].default_value = noise_scale
        tex.inputs["Detail"].default_value = 8.0
        ramp = nt.nodes.new("ShaderNodeValToRGB")
        ramp.color_ramp.elements[0].color = (base[0] * (1 - noise_amt), base[1] * (1 - noise_amt), base[2] * (1 - noise_amt), 1)
        ramp.color_ramp.elements[1].color = (min(base[0] * (1 + noise_amt), 1), min(base[1] * (1 + noise_amt), 1), min(base[2] * (1 + noise_amt), 1), 1)
        ramp.color_ramp.elements[0].position = 0.35
        ramp.color_ramp.elements[1].position = 0.7
        nt.links.new(tex.outputs["Fac"], ramp.inputs["Fac"])
        nt.links.new(ramp.outputs["Color"], bsdf.inputs["Base Color"])
    return m


M_FLOOR = mat("Floor", (0.20, 0.21, 0.22), rough=0.45, noise_scale=2.2, noise_amt=0.5)
M_WET = mat("Wet", (0.04, 0.045, 0.05), rough=0.06)
M_WALL = mat("Wall", (0.30, 0.28, 0.24), rough=0.85, noise_scale=1.4, noise_amt=0.35)
M_CEIL = mat("Ceil", (0.12, 0.12, 0.12), rough=0.9)
M_HAZ_Y = mat("HazY", (0.85, 0.65, 0.08), rough=0.6)
M_HAZ_K = mat("HazK", (0.05, 0.05, 0.05), rough=0.6)


def box(name, size, loc, material, rot=(0, 0, 0)):
    bm = bmesh.new()
    bmesh.ops.create_cube(bm, size=1.0)
    for v in bm.verts:
        v.co.x *= size[0]; v.co.y *= size[1]; v.co.z = (v.co.z + 0.5) * size[2]
    me = bpy.data.meshes.new(name); bm.to_mesh(me); bm.free()
    ob = bpy.data.objects.new(name, me); COL.objects.link(ob)
    me.materials.append(material)
    ob.location = loc; ob.rotation_euler = rot
    return ob


# ---------------------------------------------------------------- room shell
floor = box("HallFloor", (W, D, 0.2), (-W / 2, 0, -0.2), M_FLOOR)
# wet patches (glossy puddles)
for (px, py, rx, ry) in [(-4.5, 7.0, 1.6, 1.1), (2.0, 3.5, 1.3, 0.9), (-1.5, 12.0, 2.2, 1.3), (4.6, 9.5, 1.1, 0.8), (0.5, 16.0, 1.8, 1.0)]:
    bpy.ops.mesh.primitive_cylinder_add(vertices=32, radius=1.0, depth=0.012, location=(px, py, 0.006))
    ob = bpy.context.object; ob.scale = (rx, ry, 1.0); ob.data.materials.append(M_WET)

wall_l = box("WallL", (0.3, D, H), (-W / 2 - 0.15, 0, 0), M_WALL)
wall_r = box("WallR", (0.3, D, H), (W / 2 + 0.15, 0, 0), M_WALL)
wall_b = box("WallBack", (W, 0.3, H), (-W / 2, D + 0.15, 0), M_WALL)
wall_f = box("WallFront", (W, 0.3, H), (-W / 2, -0.15, 0), M_WALL)
ceil = box("Ceiling", (W, D, 0.25), (-W / 2, 0, H), M_CEIL)

# hazard-stripe band along the walls (factory marking)
for i in range(12):
    box("HazY", (0.9, 0.02, 0.22), (i * 1.3 - 7.5, 0.02, 0.15), M_HAZ_Y if i % 2 == 0 else M_HAZ_K)

# ---------------------------------------------------------------- kit GLB imports
_imported = {}


def get_kit(name):
    path = os.path.join(args.models, name + ".glb")
    if not os.path.exists(path):
        print("MISSING", path); return None
    if name in _imported:
        return _imported[name]
    before = set(bpy.data.objects)
    bpy.ops.import_scene.gltf(filepath=path)
    new = [o for o in bpy.data.objects if o not in before]
    root = bpy.data.objects.new("KIT_" + name, None); COL.objects.link(root)
    for o in new:
        if o.parent is None:
            o.parent = root
    _imported[name] = root
    return root


def place_kit(name, loc, rot_z=0.0, scale=1.0):
    root = get_kit(name)
    if root is None:
        return None
    ob = root.copy(); COL.objects.link(ob)
    for c in root.children:
        cc = c.copy(); cc.parent = ob; COL.objects.link(cc)
    ob.location = loc; ob.rotation_euler = (0, 0, rot_z); ob.scale = (scale, scale, scale)
    return ob


# ---- a row of ceiling ducts + pipes along the hall
for y in (4.0, 10.0, 16.0, 22.0):
    box("DuctCross", (W - 1.0, 0.7, 0.5), (-W / 2, y, H - 0.55), mat("M_Duct%d" % int(y), (0.32, 0.34, 0.36), rough=0.5, metal=0.6))
box("DuctLong", (0.8, D - 1.0, 0.55), (-W / 2 + 1.6, D / 2, H - 0.7), mat("M_DuctL", (0.30, 0.32, 0.34), rough=0.5, metal=0.6))
# pipe bundle along both walls
for k in range(4):
    box("Pipe%d" % k, (0.14, D - 0.5, 0.14), (-W / 2 + 0.35, D / 2, 3.6 + k * 0.32), mat("M_Pipe%d" % k, (0.28, 0.18, 0.10) if k % 2 else (0.3, 0.32, 0.3), rough=0.55, metal=0.5))
    box("PipeR%d" % k, (0.14, D - 0.5, 0.14), (W / 2 - 0.35, D / 2, 3.6 + k * 0.32), mat("M_PipeR%d" % k, (0.28, 0.18, 0.10) if k % 2 else (0.3, 0.32, 0.3), rough=0.55, metal=0.5))

# columns + kit props
for y in (5.0, 11.0, 17.0, 23.0):
    place_kit("kit_column", (-2.6, y, 0.0))
    place_kit("kit_column", (2.6, y, 0.0))

place_kit("kit_shelf", (-W / 2 + 0.75, 6.5, 0.0), rot_z=math.radians(90))
place_kit("kit_shelf", (-W / 2 + 0.75, 9.2, 0.0), rot_z=math.radians(90))
place_kit("kit_lockers", (W / 2 - 0.55, 5.5, 0.0), rot_z=math.radians(-90))
place_kit("kit_lockers", (W / 2 - 0.55, 7.2, 0.0), rot_z=math.radians(-90))
place_kit("kit_panel", (-W / 2 + 0.05, 13.0, 1.5), rot_z=math.radians(90))
place_kit("kit_pipes", (-W / 2 + 0.05, 15.0, 0.0), rot_z=math.radians(90), scale=1.2)
place_kit("kit_vent", (W / 2 - 0.05, 12.0, 2.1), rot_z=math.radians(-90))
place_kit("kit_extinguisher", (W / 2 - 0.05, 14.5, 1.4), rot_z=math.radians(-90))
place_kit("vending_machine", (W / 2 - 1.0, 20.0, 0.0), rot_z=math.radians(-90))
place_kit("item_console", (-1.0, 10.5, 0.0), rot_z=math.radians(20))

# crates / barrels / cones clutter
for (x, y, s, kit, rz) in [(-5.5, 4.2, 1.0, "crate", 0.3), (-6.0, 5.0, 0.9, "crate", 0.9), (-5.3, 5.0, 0.8, "crate", -0.2),
                           (5.5, 15.0, 1.0, "crate", 0.5), (5.9, 16.0, 1.1, "barrel", 0.0), (5.3, 16.3, 1.0, "barrel", 0.0),
                           (4.9, 8.0, 1.0, "cone_sign", 0.2), (-3.9, 12.5, 1.0, "cone_sign", -0.3),
                           (-5.8, 19.5, 1.1, "barrel", 0.0), (-5.2, 20.1, 1.0, "barrel", 0.0), (3.4, 22.5, 1.0, "crate", 1.1)]:
    place_kit(kit, (x, y, 0.0), rot_z=rz, scale=s)

# wooden pallets + workbench (procedural)
M_WOOD = mat("Wood", (0.33, 0.22, 0.12), rough=0.8, noise_scale=9, noise_amt=0.4)
for (px, py, rz) in [(-4.6, 8.2, 0.2), (3.8, 12.6, 1.2)]:
    for i in range(5):
        b = box("PalletSlat", (1.1, 0.14, 0.03), (px, py, 0.15), M_WOOD, rot=(0, 0, rz))
        b.location = (px + math.cos(rz) * (i * 0.225 - 0.45), py + math.sin(rz) * (i * 0.225 - 0.45), 0.15)
    for i in range(3):
        b = box("PalletBeam", (1.1, 0.1, 0.09), (px, py, 0.05), M_WOOD, rot=(0, 0, rz))
# workbench against the right wall
box("BenchTop", (0.75, 1.8, 0.07), (W / 2 - 1.1, 10.2, 0.88), mat("M_Steel", (0.30, 0.32, 0.35), rough=0.4, metal=0.7))
for dy in (-0.8, 0.8):
    box("BenchLeg", (0.06, 0.06, 0.86), (W / 2 - 1.4, 10.2 + dy, 0.43), M_WOOD)
    box("BenchLeg2", (0.06, 0.06, 0.86), (W / 2 - 0.8, 10.2 + dy, 0.43), M_WOOD)
box("Toolbox", (0.42, 0.2, 0.24), (W / 2 - 1.1, 10.6, 1.04), mat("M_Red", (0.55, 0.08, 0.06), rough=0.4))

# hanging industrial lamps + spot lights + emissive tubes
M_TUBE = mat("TubeEmit", (1, 1, 1), rough=0.3, emit=(1.0, 0.86, 0.62), emit_str=22.0)
M_SHADE = mat("Shade", (0.12, 0.13, 0.14), rough=0.5, metal=0.7)
lamp_ys = [2.5, 7.5, 12.5, 17.5, 22.5]
for i, ly in enumerate(lamp_ys):
    lx = -1.8 if i % 2 == 0 else 1.8
    bpy.ops.mesh.primitive_cone_add(vertices=24, radius1=0.34, radius2=0.10, depth=0.26, location=(lx, ly, 3.85))
    sh = bpy.context.object; sh.data.materials.append(M_SHADE)
    bpy.ops.mesh.primitive_cylinder_add(vertices=16, radius=0.06, depth=0.2, location=(lx, ly, 3.70))
    tb = bpy.context.object; tb.data.materials.append(M_TUBE)
    box("Cable", (0.02, 0.02, 2.4), (lx, ly, 5.1), M_SHADE)
    ld = bpy.data.lights.new("Spot%d" % i, 'SPOT')
    ld.energy = 950.0; ld.spot_size = math.radians(118); ld.spot_blend = 0.45
    ld.color = (1.0, 0.82, 0.58); ld.shadow_soft_size = 0.12
    lo = bpy.data.objects.new("Spot%d" % i, ld); COL.objects.link(lo)
    lo.location = (lx, ly, 3.82); lo.rotation_euler = (0, 0, 0)

# cold fill light at the far end (doorway glow) + red emergency lamp
fd = bpy.data.lights.new("FillFar", 'AREA'); fd.energy = 260.0; fd.size = 3.0; fd.color = (0.55, 0.70, 1.0)
fo = bpy.data.objects.new("FillFar", fd); COL.objects.link(fo); fo.location = (0, D - 1.0, 3.0); fo.rotation_euler = (math.radians(75), 0, 0)
rd = bpy.data.lights.new("RedEm", 'POINT'); rd.energy = 180.0; rd.color = (1.0, 0.12, 0.08); rd.shadow_soft_size = 0.2
ro = bpy.data.objects.new("RedEm", rd); COL.objects.link(ro); ro.location = (5.5, 21.0, 2.6)

# volumetric fog box (hall interior)
vol_mat = bpy.data.materials.new("FogVolume"); vol_mat.use_nodes = True
nt = vol_mat.node_tree
for n in list(nt.nodes):
    nt.nodes.remove(n)
out = nt.nodes.new("ShaderNodeOutputMaterial")
pv = nt.nodes.new("ShaderNodeVolumePrincipled")
pv.inputs["Density"].default_value = 0.022
pv.inputs["Color"].default_value = (0.75, 0.80, 0.86, 1)
pv.inputs["Anisotropy"].default_value = 0.55
nt.links.new(pv.outputs["Volume"], out.inputs["Volume"])
bpy.ops.mesh.primitive_cube_add(size=1.0, location=(-W / 2 + 0.0, D / 2, H / 2))
fog = bpy.context.object; fog.name = "Fog"; fog.scale = (W - 0.4, D - 0.4, H - 0.3); fog.data.materials.append(vol_mat)
fog.display_type = 'BOUNDS'

# world: near black
world = bpy.data.worlds.new("W"); sc.world = world; world.use_nodes = True
world.node_tree.nodes["Background"].inputs["Color"].default_value = (0.006, 0.008, 0.012, 1)

# camera: eye height, looking down the hall
cam_d = bpy.data.cameras.new("Cam"); cam_d.lens = 22.0
cam = bpy.data.objects.new("Cam", cam_d); COL.objects.link(cam)
cam.location = (-0.9, 0.6, 1.62)
cam.rotation_euler = (math.radians(87.5), 0, math.radians(4.0))
sc.camera = cam

os.makedirs(os.path.dirname(os.path.abspath(args.out)), exist_ok=True)
if args.blend:
    bpy.ops.wm.save_as_mainfile(filepath=os.path.abspath(args.blend))
sc.render.filepath = os.path.abspath(args.out)
sc.render.image_settings.file_format = 'PNG'
bpy.ops.render.render(write_still=True)
print("RENDERED", os.path.abspath(args.out), os.path.getsize(args.out) // 1024, "KB")
