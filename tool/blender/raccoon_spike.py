# Poskusni 3D rakunček (spike) — zgradi model in izriše PNG s prozornim ozadjem.
import bpy, math, sys
from mathutils import Vector

OUT = sys.argv[sys.argv.index('--') + 1] if '--' in sys.argv else '/tmp/rakun.png'

bpy.ops.wm.read_factory_settings(use_empty=True)
scene = bpy.context.scene

def hexcol(h, a=1.0):
    h = h.lstrip('#')
    srgb = [int(h[i:i+2], 16) / 255 for i in (0, 2, 4)]
    lin = [c / 12.92 if c <= 0.04045 else ((c + 0.055) / 1.055) ** 2.4 for c in srgb]
    return (*lin, a)

_mats = {}
def mat(name, color, rough=0.55, sss=0.0, emit=0.0, sheen=0.0):
    if name in _mats:
        return _mats[name]
    m = bpy.data.materials.new(name)
    m.use_nodes = True
    b = m.node_tree.nodes['Principled BSDF']
    b.inputs['Base Color'].default_value = hexcol(color)
    b.inputs['Roughness'].default_value = rough
    if sss:
        b.inputs['Subsurface Weight'].default_value = sss
        b.inputs['Subsurface Radius'].default_value = (0.3, 0.15, 0.1)
    if sheen:
        b.inputs['Sheen Weight'].default_value = sheen
    if emit:
        b.inputs['Emission Color'].default_value = hexcol(color)
        b.inputs['Emission Strength'].default_value = emit
    _mats[name] = m
    return m

def smooth(o, sub=2):
    for p in o.data.polygons:
        p.use_smooth = True
    if sub:
        md = o.modifiers.new('sub', 'SUBSURF')
        md.levels = sub
        md.render_levels = sub
    return o

def ball(name, loc, scale, m, rot=(0, 0, 0), sub=1, seg=48):
    bpy.ops.mesh.primitive_uv_sphere_add(segments=seg, ring_count=seg // 2, location=loc)
    o = bpy.context.object
    o.name = name
    o.scale = scale
    o.rotation_euler = [math.radians(r) for r in rot]
    o.data.materials.append(m)
    return smooth(o, sub)

def torus(name, loc, major, minor, m, rot=(0, 0, 0), scale=(1, 1, 1)):
    bpy.ops.mesh.primitive_torus_add(major_radius=major, minor_radius=minor, major_segments=64, minor_segments=24, location=loc)
    o = bpy.context.object
    o.name = name
    o.rotation_euler = [math.radians(r) for r in rot]
    o.scale = scale
    o.data.materials.append(m)
    return smooth(o, 1)

def knit(m, scale, vertical=True):
    nt = m.node_tree
    w = nt.nodes.new('ShaderNodeTexWave'); w.inputs['Scale'].default_value = scale
    w.bands_direction = 'X' if vertical else 'Z'
    bump = nt.nodes.new('ShaderNodeBump'); bump.inputs['Strength'].default_value = 0.7
    tc = nt.nodes.new('ShaderNodeTexCoord'); nt.links.new(tc.outputs['Object'], w.inputs['Vector'])
    nt.links.new(w.outputs['Fac'], bump.inputs['Height'])
    nt.links.new(bump.outputs['Normal'], nt.nodes['Principled BSDF'].inputs['Normal'])

FUR = mat('fur', '#9A94A8', rough=0.75, sheen=0.6)
LIGHT = mat('light', '#ECE8F2', rough=0.8, sheen=0.5)
DARK = mat('dark', '#3B3546', rough=0.7, sheen=0.4)
EYE = mat('eye', '#141019', rough=0.08)
SHINE = mat('shine', '#FFFFFF', emit=3.0)
PINK = mat('pink', '#F2B8A8', rough=0.7, sss=0.2)
BLUSH = mat('blush', '#F29A86', rough=0.8)
NOSE = mat('nose', '#241E2C', rough=0.25)
CAP = mat('cap', '#E8826D', rough=0.9, sheen=0.8)
BRIM = mat('brim', '#F2B84B', rough=0.9, sheen=0.8)
POM = mat('pom', '#F4EFE6', rough=1.0, sheen=1.0)
SCARF = mat('scarf', '#45B5AA', rough=0.9, sheen=0.8)
knit(CAP, 9)
knit(BRIM, 14, vertical=False)
knit(SCARF, 10)

# --- telo
ball('body', (0, 0, 0.78), (0.78, 0.68, 0.8), FUR)
ball('belly', (0, -0.42, 0.7), (0.52, 0.3, 0.55), LIGHT)
for s in (-1, 1):
    ball(f'arm{s}', (s * 0.62, -0.38, 0.72), (0.2, 0.2, 0.36), FUR, rot=(20, s * -25, 0))
    ball(f'paw{s}', (s * 0.7, -0.52, 0.42), (0.17, 0.17, 0.15), DARK)
    ball(f'foot{s}', (s * 0.38, -0.42, 0.1), (0.28, 0.36, 0.16), DARK)

# --- rep: obročki
pts = [(0.55, 0.5, 0.35), (0.85, 0.6, 0.55), (1.05, 0.62, 0.85), (1.12, 0.58, 1.15),
       (1.08, 0.52, 1.43), (0.96, 0.45, 1.66), (0.8, 0.4, 1.8)]
for i, p in enumerate(pts):
    r = 0.34 - i * 0.025
    ball(f'tail{i}', p, (r, r, r), DARK if i % 2 else FUR)

# --- glava
HZ = 1.78
ball('head', (0, 0, HZ), (0.98, 0.86, 0.82), FUR, sub=2)
# svetla lica (zgornji del obraza svetlejši kot pri rakunu)
ball('face', (0, -0.38, HZ - 0.12), (0.78, 0.45, 0.52), LIGHT)
# maska
for s in (-1, 1):
    ball(f'mask{s}', (s * 0.36, -0.62, HZ + 0.02), (0.36, 0.2, 0.25), DARK, rot=(0, s * 18, 0))
ball('bridge', (0, -0.72, HZ + 0.06), (0.16, 0.1, 0.12), DARK)
# oči
for s in (-1, 1):
    ball(f'eye{s}', (s * 0.35, -0.78, HZ + 0.03), (0.17, 0.12, 0.19), EYE)
    ball(f'shine{s}', (s * 0.3 + 0.0, -0.88, HZ + 0.11), (0.055, 0.03, 0.055), SHINE, sub=0, seg=16)
    ball(f'shine2{s}', (s * 0.39, -0.885, HZ - 0.04), (0.025, 0.015, 0.025), SHINE, sub=0, seg=12)
# smrček in nos
ball('muzzle', (0, -0.82, HZ - 0.3), (0.3, 0.2, 0.2), LIGHT)
ball('nose', (0, -1.0, HZ - 0.2), (0.1, 0.06, 0.07), NOSE)
# usta (majhen »w«)
for s in (-1, 1):
    torus(f'mouth{s}', (s * 0.05, -1.0, HZ - 0.36), 0.05, 0.012, NOSE, rot=(90, 0, 0), scale=(1, 1, 1))
# rdeča lička
for s in (-1, 1):
    ball(f'blush{s}', (s * 0.62, -0.6, HZ - 0.22), (0.15, 0.05, 0.09), BLUSH, rot=(0, 0, s * -35))
# ušesa
for s in (-1, 1):
    ball(f'ear{s}', (s * 0.9, -0.05, HZ + 0.62), (0.27, 0.13, 0.31), FUR, rot=(0, s * 38, 0))
    ball(f'earin{s}', (s * 0.88, -0.15, HZ + 0.6), (0.16, 0.06, 0.2), PINK, rot=(0, s * 38, 0))

# --- kapa: zgornja polovica krogle (boolean)
bpy.ops.mesh.primitive_uv_sphere_add(segments=64, ring_count=32, location=(0, 0.02, HZ + 0.18))
cap = bpy.context.object
cap.name = 'cap'
cap.scale = (0.98 * 1.04, 0.86 * 1.07, 1.02)
cap.data.materials.append(CAP)
bpy.ops.mesh.primitive_cube_add(size=4, location=(0, 0, HZ + 0.18 - 2.0 + 0.18))
cutter = bpy.context.object
b = cap.modifiers.new('cut', 'BOOLEAN')
b.operation = 'DIFFERENCE'
b.object = cutter
bpy.context.view_layer.objects.active = cap
bpy.ops.object.modifier_apply(modifier='cut')
bpy.data.objects.remove(cutter)
smooth(cap, 1)
torus('brim', (0, 0.02, HZ + 0.38), 0.92, 0.14, BRIM, scale=(1.04, 0.92, 1))
ball('pompom', (0, 0.0, HZ + 1.24), (0.27, 0.27, 0.27), POM, sub=2)

# --- šal
torus('scarf', (0, -0.02, 1.1), 0.6, 0.21, SCARF, scale=(1.15, 1.02, 0.62))
bpy.ops.mesh.primitive_cube_add(size=1, location=(0.32, -0.68, 0.74))
tail = bpy.context.object
tail.scale = (0.24, 0.08, 0.62)
tail.rotation_euler = (math.radians(-8), math.radians(-10), math.radians(-6))
tail.data.materials.append(SCARF)
bv = tail.modifiers.new('bev', 'BEVEL'); bv.width = 0.04; bv.segments = 4
smooth(tail, 2)
for i in range(4):
    bpy.ops.mesh.primitive_cylinder_add(radius=0.022, depth=0.12, location=(0.24 + i * 0.055, -0.72, 0.4))
    f = bpy.context.object
    f.data.materials.append(SCARF)

# --- tla (lovi senco, a ostane prozorno)
bpy.ops.mesh.primitive_plane_add(size=12, location=(0, 0, 0))
ground = bpy.context.object
ground.hide_render = True

# --- luči in kamera
bpy.ops.object.light_add(type='AREA', location=(-3, -4, 5))
key = bpy.context.object; key.data.energy = 420; key.data.size = 4
key.rotation_euler = (math.radians(50), 0, math.radians(-35))
bpy.ops.object.light_add(type='AREA', location=(4, -3, 2.5))
fill = bpy.context.object; fill.data.energy = 140; fill.data.size = 5; fill.data.color = (0.85, 0.82, 1.0)
fill.rotation_euler = (math.radians(70), 0, math.radians(55))
bpy.ops.object.light_add(type='AREA', location=(0, 4, 4))
rim = bpy.context.object; rim.data.energy = 320; rim.data.size = 3; rim.data.color = (1.0, 0.85, 0.75)
rim.rotation_euler = (math.radians(-45), 0, 0)

world = bpy.data.worlds.new('w'); scene.world = world
world.use_nodes = True
world.node_tree.nodes['Background'].inputs['Color'].default_value = hexcol('#6A5F9A')
world.node_tree.nodes['Background'].inputs['Strength'].default_value = 0.35

bpy.ops.object.camera_add(location=(0.9, -8.0, 2.1))
cam = bpy.context.object
cam.data.lens = 74
d = Vector((0, 0, 1.5)) - cam.location
cam.rotation_euler = d.to_track_quat('-Z', 'Y').to_euler()
scene.camera = cam

scene.render.engine = 'CYCLES'
scene.cycles.samples = 96
scene.cycles.use_denoising = True
scene.cycles.device = 'GPU'
scene.render.film_transparent = True
scene.render.resolution_x = 900
scene.render.resolution_y = 1000
scene.view_settings.view_transform = 'Standard'
scene.view_settings.exposure = -0.2
scene.render.filepath = OUT
bpy.ops.render.render(write_still=True)
print('WROTE', OUT)
