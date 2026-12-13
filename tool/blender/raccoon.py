# Rakunček za slog »Fun«: zgradi model, opravo, prizore doma in izriše vse gibe.
#
# Zagon (iz korena repozitorija):
#   /Applications/Blender.app/Contents/MacOS/Blender -b -P tool/blender/raccoon.py -- assets/raccoon
#
# Izbirni argumenti za hitre preizkuse:
#   --only idle,bedIdle      izriše samo naštete gibe (manifest se vedno zapiše cel)
#   --frames 0,8             izriše samo naštete sličice vsakega izbranega giba
#   --samples 32             vzorci Cycles (privzeto 32, z odstranjevanjem šuma)
#   --preview DIR m:f,...    zloži body + outfit izbranih sličic v PNG (na barvi neba)
#
# Izhod: <out>/<gib>/<plast>_NNN.webp (WebP RGBA, 440 x 440) in <out>/manifest.json.
# Model izhaja iz tool/blender/raccoon_spike.py (potrjen videz). Animacija je brez
# okostja: ključne sličice na delih modela (pivoti ušes, tačk in obročkov repa).
import bpy, bmesh, json, math, os, sys
from mathutils import Vector, Quaternion, Euler
from bpy_extras.object_utils import world_to_camera_view

ARGS = sys.argv[sys.argv.index('--') + 1:] if '--' in sys.argv else []


def _opt(name, default=None):
    if name in ARGS:
        return ARGS[ARGS.index(name) + 1]
    return default


OUT = os.path.abspath(ARGS[0] if ARGS and not ARGS[0].startswith('--') else 'assets/raccoon')
ONLY = set(_opt('--only').split(',')) if _opt('--only') else None
FRAMES = [int(x) for x in _opt('--frames').split(',')] if _opt('--frames') else None
SAMPLES = int(_opt('--samples', '32'))
PREVIEW = _opt('--preview')

FPS = 15
SIZE = 440
WEBP_QUALITY = 80

# Gibi: ime -> (sličic, zanka, pingPong, prizor). Sličica 0 je vedno mirovna poza
# prizora (enaka sličici 0 giba idle / bedIdle / cozyIdle), zadnja se vrne vanjo.
MOTIONS = {
    'idle': (24, True, True, 'out'),
    'blink': (8, False, False, 'out'),
    'wave': (20, False, False, 'out'),
    'head': (16, False, False, 'out'),
    'nose': (18, False, False, 'out'),
    'belly': (18, False, False, 'out'),
    'tail': (18, False, False, 'out'),
    'hop': (18, False, False, 'out'),
    'hit': (18, False, False, 'out'),
    'bedIdle': (24, True, True, 'bed'),
    'bedSip': (22, False, False, 'bed'),
    'cozyIdle': (24, True, True, 'cozy'),
    'cozySip': (22, False, False, 'cozy'),
    'cozyWave': (20, False, False, 'cozy'),
}

# Barve (FunPalette in potrjen spike).
TEAL = '#45B5AA'
MUSTARD = '#F2B84B'
CORAL = '#E8826D'
SNOW = '#EDE8F5'
KOZOLEC = '#7C6FA8'
KOZOLEC_DARK = '#5C5190'
SKY_NIGHT = '#2B2650'

# ---------------------------------------------------------------- scena
bpy.ops.wm.read_factory_settings(use_empty=True)
scene = bpy.context.scene


def hexcol(h, a=1.0):
    h = h.lstrip('#')
    srgb = [int(h[i:i + 2], 16) / 255 for i in (0, 2, 4)]
    lin = [c / 12.92 if c <= 0.04045 else ((c + 0.055) / 1.055) ** 2.4 for c in srgb]
    return (*lin, a)


_mats = {}


def mat(name, color, rough=0.55, sss=0.0, emit=0.0, sheen=0.0, alpha=1.0):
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
    if alpha < 1.0:
        b.inputs['Alpha'].default_value = alpha
    _mats[name] = m
    return m


def knit(m, scale, vertical=True, strength=0.6):
    """Pletenina samo kot izboklina (bump): geometrija ostane gladka."""
    nt = m.node_tree
    w = nt.nodes.new('ShaderNodeTexWave')
    w.inputs['Scale'].default_value = scale
    w.bands_direction = 'X' if vertical else 'Z'
    bump = nt.nodes.new('ShaderNodeBump')
    bump.inputs['Strength'].default_value = strength
    bump.inputs['Distance'].default_value = 0.02
    tc = nt.nodes.new('ShaderNodeTexCoord')
    nt.links.new(tc.outputs['Object'], w.inputs['Vector'])
    nt.links.new(w.outputs['Fac'], bump.inputs['Height'])
    nt.links.new(bump.outputs['Normal'], nt.nodes['Principled BSDF'].inputs['Normal'])


def stripes(m, color_a, color_b, scale):
    """Vodoravne proge (spalna kapa)."""
    nt = m.node_tree
    w = nt.nodes.new('ShaderNodeTexWave')
    w.bands_direction = 'Z'
    w.inputs['Scale'].default_value = scale
    w.inputs['Distortion'].default_value = 0.0
    ramp = nt.nodes.new('ShaderNodeValToRGB')
    ramp.color_ramp.interpolation = 'CONSTANT'
    ramp.color_ramp.elements[0].color = hexcol(color_a)
    ramp.color_ramp.elements[1].position = 0.55
    ramp.color_ramp.elements[1].color = hexcol(color_b)
    tc = nt.nodes.new('ShaderNodeTexCoord')
    nt.links.new(tc.outputs['Object'], w.inputs['Vector'])
    nt.links.new(w.outputs['Fac'], ramp.inputs['Fac'])
    nt.links.new(ramp.outputs['Color'], nt.nodes['Principled BSDF'].inputs['Base Color'])


FUR = mat('fur', '#9A94A8', rough=0.75, sheen=0.6)
LIGHT = mat('light', '#ECE8F2', rough=0.8, sheen=0.5)
DARK = mat('dark', '#3B3546', rough=0.7, sheen=0.4)
LID = mat('lid', '#3B3546', rough=0.7, sheen=0.4)  # barva maske: veka se zlije z njo
EYE = mat('eye', '#141019', rough=0.08)
SHINE = mat('shine', '#FFFFFF', emit=3.0)
PINK = mat('pink', '#F2B8A8', rough=0.7, sss=0.2)
BLUSH = mat('blush', '#F29A86', rough=0.8)
NOSE = mat('nose', '#241E2C', rough=0.25)
CAP = mat('cap', CORAL, rough=0.9, sheen=0.8)
BRIM = mat('brim', MUSTARD, rough=0.9, sheen=0.8)
POM = mat('pom', '#F4EFE6', rough=1.0, sheen=1.0)
SCARF = mat('scarf', TEAL, rough=0.9, sheen=0.8)
NIGHTCAP = mat('nightcap', TEAL, rough=0.9, sheen=0.8)
BLANKET = mat('blanket', CORAL, rough=0.95, sheen=0.8)
BLANKET_DOT = mat('blanketDot', '#D2735F', rough=0.95, sheen=0.6)
WOOD = mat('bedframe', KOZOLEC, rough=0.6)
CUSHION = mat('cushion', KOZOLEC_DARK, rough=0.9, sheen=0.7)
LINEN = mat('linen', SNOW, rough=0.9, sheen=0.5)
MUG = mat('mug', '#F4E9C8', rough=0.35)
TEA = mat('tea', '#8A5A3C', rough=0.15)
STEAM = mat('steam', '#FFFFFF', rough=1.0, emit=0.5, alpha=0.22)
PUFF = mat('puff', '#F4EFE6', rough=1.0, emit=0.4, alpha=0.7)
knit(CAP, 9)
knit(BRIM, 14, vertical=False)
knit(SCARF, 10)
knit(NIGHTCAP, 10)
stripes(NIGHTCAP, TEAL, '#F4EFE6', 3.2)
knit(BLANKET, 7, strength=0.4)

COLS = {}
for cname in ('RACCOON', 'OUTFIT', 'NIGHTCAP', 'CUP', 'BED', 'COZY'):
    c = bpy.data.collections.new(cname)
    scene.collection.children.link(c)
    COLS[cname] = c


def to_col(o, cname):
    for c in list(o.users_collection):
        c.objects.unlink(o)
    COLS[cname].objects.link(o)
    return o


def smooth(o, sub=2):
    if o.type == 'MESH':
        for p in o.data.polygons:
            p.use_smooth = True
    if sub:
        md = o.modifiers.new('sub', 'SUBSURF')
        md.levels = sub
        md.render_levels = sub
    return o


def ball(name, loc, scale, m, rot=(0, 0, 0), sub=1, seg=48, col='RACCOON'):
    bpy.ops.mesh.primitive_uv_sphere_add(segments=seg, ring_count=seg // 2, location=loc)
    o = bpy.context.object
    o.name = name
    o.scale = scale
    o.rotation_euler = [math.radians(r) for r in rot]
    o.data.materials.append(m)
    to_col(o, col)
    return smooth(o, sub)


def torus(name, loc, major, minor, m, rot=(0, 0, 0), scale=(1, 1, 1), col='RACCOON', sub=1):
    bpy.ops.mesh.primitive_torus_add(major_radius=major, minor_radius=minor,
                                     major_segments=64, minor_segments=24, location=loc)
    o = bpy.context.object
    o.name = name
    o.rotation_euler = [math.radians(r) for r in rot]
    o.scale = scale
    o.data.materials.append(m)
    to_col(o, col)
    return smooth(o, sub)


def box(name, loc, dims, m, bevel=0.1, rot=(0, 0, 0), col='RACCOON', sub=2):
    bpy.ops.mesh.primitive_cube_add(size=1, location=loc)
    o = bpy.context.object
    o.name = name
    o.scale = dims
    o.rotation_euler = [math.radians(r) for r in rot]
    bpy.ops.object.transform_apply(location=False, rotation=False, scale=True)
    o.data.materials.append(m)
    if bevel:
        bv = o.modifiers.new('bev', 'BEVEL')
        bv.width = bevel
        bv.segments = 4
    to_col(o, col)
    return smooth(o, sub)


def cyl(name, loc, r, depth, m, rot=(0, 0, 0), col='RACCOON', sub=1, verts=48):
    bpy.ops.mesh.primitive_cylinder_add(radius=r, depth=depth, location=loc, vertices=verts)
    o = bpy.context.object
    o.name = name
    o.rotation_euler = [math.radians(r_) for r_ in rot]
    o.data.materials.append(m)
    if sub:
        bv = o.modifiers.new('bev', 'BEVEL')
        bv.width = min(r, depth) * 0.25
        bv.segments = 3
    to_col(o, col)
    return smooth(o, sub)


def empty(name, loc, col='RACCOON'):
    o = bpy.data.objects.new(name, None)
    o.location = loc
    o.empty_display_size = 0.2
    COLS[col].objects.link(o)
    return o


def world_loc(o):
    p = Vector(o.location)
    q = o.parent
    while q is not None:
        p += q.location
        q = q.parent
    return p


def parent(child, par):
    """Starš je ob gradnji samo premaknjen (brez vrtenja in raztega)."""
    wl = Vector(child.location)
    child.parent = par
    child.location = wl - world_loc(par)
    return child


# ---------------------------------------------------------------- rakunček
HZ = 1.78
root = empty('root', (0, 0, 0))

# telo
body = parent(ball('body', (0, 0, 0.78), (0.78, 0.68, 0.8), FUR), root)
belly = parent(ball('belly', (0, -0.42, 0.7), (0.52, 0.3, 0.55), LIGHT), root)
feet = [parent(ball(f'foot{s}', (s * 0.38, -0.42, 0.1), (0.28, 0.36, 0.16), DARK), root) for s in (-1, 1)]

# roke: ovoj med ramo in tačko (postavi ga place_limb)
SHOULDER = {s: Vector((s * 0.52, -0.28, 1.02)) for s in (-1, 1)}
PAW_REST = {s: Vector((s * 0.7, -0.52, 0.42)) for s in (-1, 1)}
arms, paws = {}, {}
for s in (-1, 1):
    a = parent(ball(f'arm{s}', (0, 0, 0), (1, 1, 1), FUR), root)
    a.rotation_mode = 'QUATERNION'
    arms[s] = a
    paws[s] = parent(ball(f'paw{s}', PAW_REST[s], (0.17, 0.17, 0.15), DARK), root)

# rep: obročki na verigi pivotov (faza se zamika vzdolž repa)
TAIL_PTS = [(0.55, 0.5, 0.35), (0.85, 0.6, 0.55), (1.05, 0.62, 0.85), (1.12, 0.58, 1.15),
            (1.08, 0.52, 1.43), (0.96, 0.45, 1.66), (0.8, 0.4, 1.8)]
tail_joints, tail_rings = [], []
prev = root
for i, p in enumerate(TAIL_PTS):
    jp = (0.42, 0.42, 0.25) if i == 0 else TAIL_PTS[i - 1]
    j = parent(empty(f'tailJ{i}', jp), prev)
    r = 0.34 - i * 0.025
    ring = parent(ball(f'tail{i}', p, (r, r, r), DARK if i % 2 else FUR), j)
    tail_joints.append(j)
    tail_rings.append(ring)
    prev = j

# glava (vse na pivotu vratu)
head_pivot = parent(empty('headPivot', (0, -0.05, 1.2)), root)
head_parts = []


def hp(o):
    head_parts.append(o)
    return parent(o, head_pivot)


head = hp(ball('head', (0, 0, HZ), (0.98, 0.86, 0.82), FUR, sub=2))
face = hp(ball('face', (0, -0.38, HZ - 0.12), (0.78, 0.45, 0.52), LIGHT))
for s in (-1, 1):
    hp(ball(f'mask{s}', (s * 0.36, -0.62, HZ + 0.02), (0.36, 0.2, 0.25), DARK, rot=(0, s * 18, 0)))
hp(ball('bridge', (0, -0.72, HZ + 0.06), (0.16, 0.1, 0.12), DARK))
eyes, lids, shines = {}, {}, {}
for s in (-1, 1):
    e = hp(ball(f'eye{s}', (s * 0.35, -0.78, HZ + 0.03), (0.17, 0.12, 0.19), EYE))
    eyes[s] = e
    # veka: polobla okoli očesa, otrok očesa (sledi njegovemu raztegu)
    bpy.ops.mesh.primitive_uv_sphere_add(segments=48, ring_count=24, radius=1.07)
    lid = bpy.context.object
    lid.name = f'lid{s}'
    bm = bmesh.new()
    bm.from_mesh(lid.data)
    bmesh.ops.delete(bm, geom=[v for v in bm.verts if v.co.z < -0.02], context='VERTS')
    bm.to_mesh(lid.data)
    bm.free()
    lid.data.materials.append(LID)
    to_col(lid, 'RACCOON')
    smooth(lid, 1)
    lid.parent = e
    lids[s] = lid
    sh1 = hp(ball(f'shine{s}', (s * 0.3, -0.88, HZ + 0.11), (0.055, 0.03, 0.055), SHINE, sub=0, seg=16))
    sh2 = hp(ball(f'shine2{s}', (s * 0.39, -0.885, HZ - 0.04), (0.025, 0.015, 0.025), SHINE, sub=0, seg=12))
    shines[s] = (sh1, sh2)
muzzle = hp(ball('muzzle', (0, -0.82, HZ - 0.3), (0.3, 0.2, 0.2), LIGHT))
nose = hp(ball('nose', (0, -1.0, HZ - 0.2), (0.1, 0.06, 0.07), NOSE))
for s in (-1, 1):
    hp(torus(f'mouth{s}', (s * 0.05, -1.0, HZ - 0.36), 0.05, 0.012, NOSE, rot=(90, 0, 0)))
    hp(ball(f'blush{s}', (s * 0.62, -0.6, HZ - 0.22), (0.15, 0.05, 0.09), BLUSH, rot=(0, 0, s * -35)))

# ušesa: pivot na dnu, gledajo navzven
ear_pivots, ears = {}, {}
for s in (-1, 1):
    ang = math.radians(42)
    axis = Vector((s * math.sin(ang), 0, math.cos(ang)))
    c = Vector((s * 0.95, -0.05, HZ + 0.62))
    piv = parent(empty(f'earPivot{s}', c - axis * 0.26), head_pivot)
    ear_pivots[s] = piv
    e1 = parent(ball(f'ear{s}', c, (0.27, 0.13, 0.31), FUR, rot=(0, s * 42, 0)), piv)
    e2 = parent(ball(f'earin{s}', c + Vector((-s * 0.02, -0.1, -0.02)), (0.16, 0.06, 0.2), PINK, rot=(0, s * 42, 0)), piv)
    ears[s] = (e1, e2)

# kihanje: oblaček pred nosom (viden samo med gibom nose)
puff_pivot = parent(empty('puffPivot', (0.2, -1.3, HZ - 0.12)), head_pivot)
for k, (dx, dz, r) in enumerate([(0, 0, 0.13), (0.12, 0.06, 0.1), (-0.1, 0.07, 0.09), (0.04, 0.14, 0.08)]):
    parent(ball(f'puff{k}', (0.24 + dx, -1.32, HZ - 0.1 + dz), (r, r, r), PUFF, sub=1, seg=24), puff_pivot)

# ---------------------------------------------------------------- oprava (plast outfit)
# kapa: zgornja polovica krogle, sede na glavo brez reže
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
to_col(cap, 'OUTFIT')
smooth(cap, 1)
parent(cap, head_pivot)
brim = parent(torus('brim', (0, 0.02, HZ + 0.38), 0.92, 0.14, BRIM, scale=(1.04, 0.92, 1), col='OUTFIT'), head_pivot)
pompom = parent(ball('pompom', (0, 0.0, HZ + 1.24), (0.27, 0.27, 0.27), POM, sub=2, col='OUTFIT'), head_pivot)

# šal: tesno objame vrat (notranji rob je v telesu in glavi), en konec visi naprej
scarf = parent(torus('scarf', (0, -0.04, 1.13), 0.55, 0.2, SCARF, scale=(1.12, 1.0, 0.68), col='OUTFIT'), root)
scarf_knot = parent(ball('scarfKnot', (0.3, -0.68, 1.02), (0.17, 0.12, 0.14), SCARF, col='OUTFIT'), root)
knit_end = box('scarfEnd', (0.33, -0.74, 0.66), (0.24, 0.08, 0.62), SCARF, bevel=0.04,
               rot=(-10, -8, -5), col='OUTFIT')
parent(knit_end, root)
for i in range(4):
    f_ = cyl(f'fringe{i}', (0.27 + i * 0.05, -0.79, 0.31), 0.022, 0.12, SCARF, rot=(-10, -8, -5), col='OUTFIT', sub=0)
    parent(f_, root)

# ---------------------------------------------------------------- spalna kapa (doma, plast body)
cu = bpy.data.curves.new('nightcapCurve', 'CURVE')
cu.dimensions = '3D'
cu.bevel_depth = 1.0
cu.bevel_resolution = 8
cu.use_fill_caps = True
sp = cu.splines.new('NURBS')
nc_pts = [((0, 0.0, HZ + 0.3), 0.93), ((0, 0.02, HZ + 0.85), 0.72), ((0.2, 0.05, HZ + 1.3), 0.42),
          ((0.75, 0.05, HZ + 1.45), 0.22), ((1.15, 0.0, HZ + 1.1), 0.11), ((1.22, -0.02, HZ + 0.85), 0.07)]
sp.points.add(len(nc_pts) - 1)
for pt, (co, r) in zip(sp.points, nc_pts):
    pt.co = (*co, 1.0)
    pt.radius = r
sp.order_u = 3
sp.use_endpoint_u = True
sp.resolution_u = 24
nightcap = bpy.data.objects.new('nightcap', cu)
nightcap.data.materials.append(NIGHTCAP)
nightcap.scale = (1.0, 0.9, 1.0)
COLS['NIGHTCAP'].objects.link(nightcap)
parent(nightcap, head_pivot)
parent(torus('nightcapBand', (0, 0.0, HZ + 0.36), 0.88, 0.12, POM, scale=(1.04, 0.92, 1), col='NIGHTCAP'), head_pivot)
nc_pom = parent(ball('nightcapPom', (1.24, -0.04, HZ + 0.74), (0.18, 0.18, 0.18), POM, sub=2, col='NIGHTCAP'), head_pivot)

# ---------------------------------------------------------------- skodelica (doma)
cup_pivot = parent(empty('cupPivot', (0, -1.05, 1.0), col='CUP'), root)
mug = parent(cyl('mug', (0, -1.05, 1.0), 0.17, 0.3, MUG, col='CUP'), cup_pivot)
parent(torus('mugRim', (0, -1.05, 1.15), 0.16, 0.022, MUG, col='CUP'), cup_pivot)
parent(cyl('tea', (0, -1.05, 1.13), 0.15, 0.03, TEA, col='CUP', sub=0), cup_pivot)
parent(torus('handle', (0.2, -1.05, 1.0), 0.08, 0.025, MUG, rot=(90, 0, 0), col='CUP'), cup_pivot)
steam = []
for k, dx in enumerate((-0.05, 0.06)):
    sp_ = parent(empty(f'steam{k}', (dx, -1.05, 1.18), col='CUP'), cup_pivot)
    for j in range(3):
        r = 0.04 - j * 0.008
        parent(ball(f'steam{k}_{j}', (dx + (0.03 if j % 2 else -0.02), -1.05, 1.24 + j * 0.11),
                    (r, r, r * 1.6), STEAM, sub=1, seg=16, col='CUP'), sp_)
    steam.append(sp_)

# ---------------------------------------------------------------- postelja (bedIdle, bedSip)
BED_LIFT = 0.42  # rakunček sedi na žimnici
box('bedFrame', (0.7, 0.15, -0.3), (3.9, 2.3, 0.9), WOOD, bevel=0.18, col='BED')
box('mattress', (0.7, 0.15, 0.22), (3.7, 2.2, 0.32), LINEN, bevel=0.12, col='BED')
box('headboard', (-1.3, 0.15, 0.7), (0.32, 2.4, 2.9), WOOD, bevel=0.15, col='BED')
ball('pillow', (0.05, 0.9, 1.18), (1.5, 0.42, 0.42), LINEN, rot=(-25, 0, 0), col='BED')
box('blanket', (0.8, -0.05, 0.66), (3.7, 2.4, 0.7), BLANKET, bevel=0.28, col='BED')
ball('blanketLap', (0.05, -0.4, 0.98), (0.98, 0.85, 0.22), BLANKET, col='BED')
cyl('blanketTrim', (0.8, -1.2, 0.84), 0.075, 3.5, BRIM, rot=(0, 90, 0), col='BED')
for k, (x, y) in enumerate([(1.3, -0.7), (1.95, -0.25), (2.35, -0.85), (1.6, 0.45), (2.3, 0.5)]):
    ball(f'dot{k}', (x, y, 1.0), (0.1, 0.1, 0.02), BLANKET_DOT, sub=1, seg=16, col='BED')
for k, (x, z) in enumerate([(0.2, 0.55), (1.0, 0.45), (1.8, 0.6), (2.45, 0.42)]):
    ball(f'dotF{k}', (x, -1.26, z), (0.1, 0.02, 0.1), BLANKET_DOT, sub=1, seg=16, col='BED')

# ---------------------------------------------------------------- na toplem (cozy*)
ball('cushion', (0, 0.1, -0.05), (1.55, 1.35, 0.38), CUSHION, col='COZY')
ball('nest', (0, -0.18, 0.3), (1.22, 1.08, 0.5), BLANKET, col='COZY')
torus('nestHem', (0, -0.12, 0.7), 0.78, 0.12, BRIM, scale=(1.08, 0.95, 0.55), col='COZY')
for k, (x, z) in enumerate([(-0.75, 0.25), (0.6, 0.15), (-0.2, 0.05), (0.95, 0.35)]):
    ball(f'nestDot{k}', (x, -1.12 + abs(x) * 0.35, z), (0.09, 0.02, 0.09), BLANKET_DOT, sub=1, seg=16, col='COZY')
# odeja čez ramena: lupina okoli hrbta, spredaj odprta
bpy.ops.mesh.primitive_uv_sphere_add(segments=64, ring_count=32, location=(0, 0.02, 0.86))
cape = bpy.context.object
cape.name = 'cape'
cape.scale = (0.86, 0.76, 0.86)
bpy.ops.object.transform_apply(location=False, rotation=False, scale=True)
bm = bmesh.new()
bm.from_mesh(cape.data)
bmesh.ops.delete(bm, geom=[v for v in bm.verts if v.co.y < -0.42 or v.co.z < -0.6], context='VERTS')
bm.to_mesh(cape.data)
bm.free()
cape.data.materials.append(BLANKET)
sol = cape.modifiers.new('thick', 'SOLIDIFY')
sol.thickness = 0.07
to_col(cape, 'COZY')
smooth(cape, 2)
parent(cape, root)
termofor = parent(empty('termofor', (-0.18, -0.92, 0.98), col='COZY'), root)
parent(box('bottle', (-0.18, -0.92, 0.98), (0.62, 0.22, 0.5), SCARF, bevel=0.1, col='COZY'), termofor)
parent(cyl('bottleNeck', (-0.18, -0.92, 1.28), 0.08, 0.14, SCARF, col='COZY'), termofor)
parent(cyl('bottleCap', (-0.18, -0.92, 1.37), 0.095, 0.08, BRIM, col='COZY'), termofor)

# ---------------------------------------------------------------- luči, svet, kamere
bpy.ops.object.light_add(type='AREA', location=(-3, -4, 5))
key = bpy.context.object
key.data.energy = 420
key.data.size = 4
key.rotation_euler = (math.radians(50), 0, math.radians(-35))
bpy.ops.object.light_add(type='AREA', location=(4, -3, 2.5))
fill = bpy.context.object
fill.data.energy = 140
fill.data.size = 5
fill.data.color = (0.85, 0.82, 1.0)
fill.rotation_euler = (math.radians(70), 0, math.radians(55))
bpy.ops.object.light_add(type='AREA', location=(0, 4, 4))
rim = bpy.context.object
rim.data.energy = 320
rim.data.size = 3
rim.data.color = (1.0, 0.85, 0.75)
rim.rotation_euler = (math.radians(-45), 0, 0)

world = bpy.data.worlds.new('w')
scene.world = world
world.use_nodes = True
world.node_tree.nodes['Background'].inputs['Color'].default_value = hexcol('#6A5F9A')
world.node_tree.nodes['Background'].inputs['Strength'].default_value = 0.35


def camera(name, loc, target, lens):
    bpy.ops.object.camera_add(location=loc)
    c = bpy.context.object
    c.name = name
    c.data.lens = lens
    c.rotation_euler = (Vector(target) - c.location).to_track_quat('-Z', 'Y').to_euler()
    return c


CAMS = {
    # zunaj: prostor nad glavo za poskok in pomah
    'out': camera('camOut', (0.9, -9.4, 2.5), (0.22, 0, 1.92), 77),
    'bed': camera('camBed', (1.1, -10.5, 3.7), (0.55, 0, 1.35), 72),
    'cozy': camera('camCozy', (0.8, -9.6, 2.5), (0.1, 0, 1.45), 60),
}

# ---------------------------------------------------------------- izris
scene.render.engine = 'CYCLES'
scene.cycles.samples = SAMPLES
scene.cycles.use_denoising = True
scene.cycles.use_adaptive_sampling = True
try:
    prefs = bpy.context.preferences.addons['cycles'].preferences
    prefs.compute_device_type = 'METAL'
    prefs.get_devices()
    for d in prefs.devices:
        d.use = True
    scene.cycles.device = 'GPU'
except Exception as ex:  # brez GPU izriše CPU
    print('GPU unavailable:', ex)
scene.render.use_persistent_data = True
scene.render.film_transparent = True
scene.render.resolution_x = SIZE
scene.render.resolution_y = SIZE
scene.render.resolution_percentage = 100
scene.render.fps = FPS
scene.view_settings.view_transform = 'Standard'
scene.view_settings.look = 'None'
scene.view_settings.exposure = -0.2
scene.render.image_settings.file_format = 'WEBP'
scene.render.image_settings.color_mode = 'RGBA'
scene.render.image_settings.quality = WEBP_QUALITY


# ---------------------------------------------------------------- poza
def clamp01(x):
    return max(0.0, min(1.0, x))


def ease(x):
    x = clamp01(x)
    return (1 - math.cos(math.pi * x)) / 2


def kf(t, pts):
    """Gladka interpolacija med (čas, vrednost) točkami; vrednost je število ali Vector."""
    if t <= pts[0][0]:
        return pts[0][1]
    for (t0, v0), (t1, v1) in zip(pts, pts[1:]):
        if t <= t1:
            u = ease((t - t0) / (t1 - t0)) if t1 > t0 else 1.0
            return v0 + (v1 - v0) * u
    return pts[-1][1]


def win(t, a, b, c, d):
    """Okno: 0 do a, naraste do b, drži do c, pade do d."""
    return kf(t, [(a, 0.0), (b, 1.0), (c, 1.0), (d, 0.0)])


V = Vector


class Pose:
    def __init__(self):
        self.root_loc = V((0, 0, 0))
        self.root_rot = V((0, 0, 0))  # stopinje
        self.root_scale = V((1, 1, 1))
        self.head_rot = V((0, 0, 0))
        self.head_loc = V((0, 0, 0))
        self.ear = {-1: 0.0, 1: 0.0}  # stopinje, + = navzven
        self.lid = {-1: 0.0, 1: 0.0}  # 0 odprto, 0.5 priprto, 1 zaprto
        self.paw = dict(PAW_REST)
        self.tail = [0.0] * len(TAIL_PTS)  # stopinje okoli osi pogleda
        self.pom_z = 0.0
        self.pom_s = 1.0
        self.puff = 0.0
        self.cup = V((0, -1.05, 1.0))
        self.cup_tilt = 0.0
        self.steam = 0.0


BASE = {}


def record_base():
    for o in bpy.data.objects:
        BASE[o.name] = (V(o.location), Euler(o.rotation_euler), V(o.scale))


def place_limb(s, paw):
    """Ovoj roke od rame do tačke."""
    a = arms[s]
    sh = SHOULDER[s]
    d = paw - sh
    a.location = sh + d * 0.5
    a.rotation_quaternion = V((0, 0, 1)).rotation_difference(d.normalized())
    a.scale = (0.2, 0.2, max(0.3, d.length * 0.5 + 0.05))
    paws[s].location = paw


def set_rot(o, deg):
    b = BASE[o.name][1]
    o.rotation_euler = (b.x + math.radians(deg[0]), b.y + math.radians(deg[1]), b.z + math.radians(deg[2]))


def apply_pose(p):
    root.location = p.root_loc
    root.rotation_euler = [math.radians(v) for v in p.root_rot]
    root.scale = p.root_scale
    head_pivot.location = BASE['headPivot'][0] + p.head_loc
    set_rot(head_pivot, p.head_rot)
    for s in (-1, 1):
        set_rot(ear_pivots[s], (0, s * p.ear[s], 0))
        c = clamp01(p.lid[s])
        # c = 1 pusti spodaj tanek polmesec očesa (zaprte oči kot »‿«)
        ang = -130 + 260 * c if c <= 0.5 else 70 * (c - 0.5)
        lids[s].rotation_euler = (math.radians(ang), 0, 0)
        big = 1.0 - clamp01((c - 0.3) / 0.15)
        small = 1.0 - clamp01((c - 0.72) / 0.1)
        for o, k in zip(shines[s], (big, small)):
            o.scale = BASE[o.name][2] * max(k, 0.0001)
        place_limb(s, p.paw[s])
    for j, a in zip(tail_joints, p.tail):
        set_rot(j, (0, a, 0))
    pompom.location = BASE['pompom'][0] + V((0, 0, p.pom_z))
    pompom.scale = BASE['pompom'][2] * p.pom_s
    pv = max(p.puff, 0.0001)
    puff_pivot.scale = (pv, pv, pv)
    cup_pivot.location = p.cup
    cup_pivot.rotation_euler = (math.radians(p.cup_tilt), 0, 0)
    for k, sp_ in enumerate(steam):
        ph = p.steam + k * 0.5
        sp_.rotation_euler = (0, math.radians(6 * math.sin(math.pi * ph)), 0)
        sp_.scale = (1, 1, 0.85 + 0.2 * (0.5 + 0.5 * math.sin(math.pi * (ph + 0.3))))


ANIMATED = []


def key_all(frame):
    for o in ANIMATED:
        o.keyframe_insert('location', frame=frame)
        o.keyframe_insert('scale', frame=frame)
        if o.rotation_mode == 'QUATERNION':
            o.keyframe_insert('rotation_quaternion', frame=frame)
        else:
            o.keyframe_insert('rotation_euler', frame=frame)


def scene_base(kind):
    """Mirovna poza prizora (sličica 0 vseh gibov tega prizora)."""
    p = Pose()
    if kind == 'bed':
        p.root_loc = V((0, 0, BED_LIFT))
        p.root_rot = V((-9, 0, 0))
        p.lid = {-1: 0.7, 1: 0.7}
        p.cup = V((0, -1.02, 0.86))
        p.paw = {s: V((s * 0.24, -1.0, 0.84)) for s in (-1, 1)}
        p.tail = [72.0] + [0.0] * (len(TAIL_PTS) - 1)  # rep pod odejo
        p.head_rot = V((3, -4, 0))
    elif kind == 'cozy':
        p.lid = {-1: 0.12, 1: 0.12}
        p.cup = V((0.52, -1.0, 1.08))
        p.paw = {-1: V((-0.36, -1.08, 1.12)), 1: V((0.76, -0.98, 1.02))}
        p.head_rot = V((0, 3, 0))
    return p


def breathe(p, s, depth=1.0):
    p.root_scale = V((1 + 0.012 * s * depth, 1 + 0.012 * s * depth, 1 + 0.016 * s * depth))


def tail_wave(p, t, amp, cycles, delay=0.035, w=1.0):
    amps = [amp * (1.6 if i == 0 else 0.75) for i in range(len(TAIL_PTS))]
    p.tail = [a * w * math.sin(2 * math.pi * cycles * (t - i * delay)) for i, a in enumerate(amps)]


def pose_for(name, f, n):
    kind = MOTIONS[name][3]
    t = f / (n - 1)
    p = scene_base(kind)
    if name == 'idle':
        s = ease(t)
        breathe(p, s)
        p.head_rot = V((-1.5 * s, 1.5 * s, 0))
        p.tail = [5.0 * ease((t - i * 0.04) / (1 - 6 * 0.04)) * (1.4 if i == 0 else 0.7) for i in range(len(TAIL_PTS))]
        p.pom_z = 0.02 * s
    elif name == 'blink':
        c = math.sin(math.pi * t) ** 0.6
        p.lid = {-1: c, 1: c}
    elif name == 'wave':
        w = win(t, 0.0, 0.25, 0.75, 1.0)
        up = V((0.98, -0.5, 1.78))
        osc = math.sin(2 * math.pi * 3 * clamp01((t - 0.25) / 0.5)) * win(t, 0.2, 0.3, 0.7, 0.8)
        p.paw[1] = PAW_REST[1].lerp(up, w) + V((0.16 * osc, 0, 0.05 * abs(osc)))
        p.head_rot = V((-2 * w, -6 * w, 4 * w))
        p.root_rot = V((0, -2.5 * w, 0))
        p.lid = {-1: 0.18 * w, 1: 0.18 * w}
    elif name == 'head':
        flap = math.sin(2 * math.pi * t) ** 2
        p.ear = {-1: 20 * flap, 1: 20 * flap}
        p.pom_z = 0.16 * flap
        p.pom_s = 1 + 0.15 * flap
        p.head_rot = V((3 * flap, 0, 0))
        p.lid = {-1: 0.4 * math.sin(math.pi * t), 1: 0.4 * math.sin(math.pi * t)}
    elif name == 'nose':
        inhale = kf(t, [(0, 0.0), (0.33, 1.0), (0.42, 0.0)])
        snap = kf(t, [(0.33, 0.0), (0.42, 1.0), (0.6, 0.6), (1.0, 0.0)])
        p.head_rot = V((-11 * inhale + 13 * snap, 0, 0))
        p.root_scale = V((1 + 0.04 * snap, 1 + 0.04 * snap, 1 + 0.03 * inhale - 0.06 * snap))
        lid = kf(t, [(0, 0.0), (0.3, 0.6), (0.4, 1.0), (0.7, 1.0), (1.0, 0.0)])
        p.lid = {-1: lid, 1: lid}
        p.puff = kf(t, [(0.36, 0.0), (0.5, 1.0), (0.66, 1.3), (0.85, 0.0)])
        p.ear = {-1: 10 * snap, 1: 10 * snap}
    elif name == 'belly':
        w = win(t, 0.0, 0.12, 0.8, 1.0)
        g = math.sin(2 * math.pi * 4.5 * t)
        p.root_loc = V((0.05 * g * w, 0, 0))
        p.root_scale = V((1 + 0.035 * abs(g) * w, 1 + 0.035 * abs(g) * w, 1 - 0.035 * abs(g) * w))
        p.head_rot = V((-3 * w, 4 * g * w, 0))
        c = 0.95 * win(t, 0.0, 0.15, 0.8, 0.95)
        p.lid = {-1: c, 1: c}
        p.paw = {s: PAW_REST[s].lerp(V((s * 0.38, -0.8, 0.62)), w) for s in (-1, 1)}
    elif name == 'tail':
        w = win(t, 0.0, 0.12, 0.8, 1.0)
        tail_wave(p, t, 14, 2.0, w=w)
        p.root_rot = V((0, -2 * w * math.sin(4 * math.pi * t), 0))
        p.head_rot = V((0, 0, -8 * w))
    elif name == 'hop':
        z = 0.0
        if 0.18 < t < 0.78:
            u = (t - 0.48) / 0.3
            z = 0.55 * (1 - u * u)
        squash = kf(t, [(0, 0.0), (0.14, 1.0), (0.24, -0.7), (0.48, 0.0), (0.74, -0.3), (0.84, 1.0), (1.0, 0.0)])
        p.root_loc = V((0, 0, z))
        p.root_scale = V((1 + 0.08 * squash, 1 + 0.08 * squash, 1 - 0.11 * squash))
        air = win(t, 0.16, 0.4, 0.6, 0.86)
        p.paw = {s: PAW_REST[s].lerp(V((s * 0.95, -0.45, 1.25)), air) for s in (-1, 1)}
        p.ear = {-1: -10 * air + 14 * max(squash, 0) * (t > 0.6), 1: -10 * air + 14 * max(squash, 0) * (t > 0.6)}
        p.pom_z = -0.1 * air + 0.12 * max(squash, 0) * (t > 0.6)
        lid = 0.85 * air
        p.lid = {-1: lid, 1: lid}
    elif name == 'hit':
        knock = kf(t, [(0, 0.0), (0.08, 1.0), (0.3, 0.7), (0.65, 0.0)])
        shake = math.sin(2 * math.pi * 3 * clamp01((t - 0.3) / 0.45)) * win(t, 0.25, 0.35, 0.65, 0.8)
        p.head_rot = V((-14 * knock, 0, 12 * shake))
        p.root_rot = V((0, 6 * knock, 0))
        p.root_scale = V((1 + 0.04 * knock, 1 + 0.04 * knock, 1 - 0.05 * knock))
        p.ear = {-1: 22 * knock, 1: 22 * knock}
        p.pom_z = -0.08 * knock + 0.05 * shake
        lid = kf(t, [(0, 0.0), (0.06, 1.0), (0.45, 1.0), (0.62, 0.0)])
        p.lid = {-1: lid, 1: lid}
    elif name in ('bedIdle', 'cozyIdle'):
        s = ease(t)
        breathe(p, s, 1.3 if kind == 'bed' else 1.0)
        p.head_rot = p.head_rot + V((2.5 * s if kind == 'bed' else -1.5 * s, 0, 0))
        p.steam = 2 * t
        if kind == 'cozy':
            p.tail = [3.0 * ease((t - i * 0.04) / (1 - 6 * 0.04)) for i in range(len(TAIL_PTS))]
    elif name in ('bedSip', 'cozySip'):
        w = kf(t, [(0, 0.0), (0.32, 1.0), (0.68, 1.0), (1.0, 0.0)])
        mouth = V((0.02, -1.22, 1.38)) if kind == 'bed' else V((0.08, -1.22, 1.4))
        cup0 = p.cup
        p.cup = cup0.lerp(mouth, w)
        p.cup_tilt = -24 * w
        if kind == 'bed':
            p.paw = {s: p.cup + V((s * 0.22, 0.04, -0.04)) for s in (-1, 1)}
        else:
            p.paw[1] = p.paw[1] + (p.cup - cup0)
        p.head_rot = p.head_rot + V((6 * w, 0, 0))
        base_lid = p.lid[1]
        lid = base_lid + (0.97 - base_lid) * win(t, 0.2, 0.35, 0.7, 0.88)
        p.lid = {-1: lid, 1: lid}
        p.steam = 2 * t
    elif name == 'cozyWave':
        w = win(t, 0.0, 0.25, 0.75, 1.0)
        up = V((-0.98, -0.55, 1.78))
        osc = math.sin(2 * math.pi * 3 * clamp01((t - 0.25) / 0.5)) * win(t, 0.2, 0.3, 0.7, 0.8)
        p.paw[-1] = p.paw[-1].lerp(up, w) + V((-0.16 * osc, 0, 0.05 * abs(osc)))
        p.head_rot = p.head_rot + V((-2 * w, 6 * w, -4 * w))
        p.lid = {-1: 0.12 + 0.1 * w, 1: 0.12 + 0.1 * w}
    return p


record_base()
ANIMATED[:] = [root, head_pivot, puff_pivot, pompom, cup_pivot, *ear_pivots.values(), *lids.values(),
               *[o for pair in shines.values() for o in pair], *arms.values(), *paws.values(),
               *tail_joints, *steam]
# Vse premične dele sprostimo v izhodiščno pozo zunaj.
apply_pose(scene_base('out'))
record_base()


def layer_col(name):
    return bpy.context.view_layer.layer_collection.children[name]


def configure(kind, layer):
    """kind: out/bed/cozy, layer: body/outfit."""
    scene.camera = CAMS[kind]
    lc = {n: layer_col(n) for n in COLS}
    for n, c in lc.items():
        c.exclude = False
        c.holdout = False
    lc['OUTFIT'].exclude = not (kind == 'out' and layer == 'outfit')
    lc['RACCOON'].holdout = layer == 'outfit'
    lc['NIGHTCAP'].exclude = kind != 'bed'
    lc['CUP'].exclude = kind == 'out'
    lc['BED'].exclude = kind != 'bed'
    lc['COZY'].exclude = kind != 'cozy'
    # puff in termofor sta v RACCOON / COZY; pri outfit sta skrita s holdout
    bpy.context.view_layer.update()


def clear_anim():
    for o in ANIMATED:
        o.animation_data_clear()


def build_motion(name):
    n = MOTIONS[name][0]
    clear_anim()
    for f in range(n):
        apply_pose(pose_for(name, f, n))
        key_all(f)
    scene.frame_start = 0
    scene.frame_end = n - 1


def render_motion(name, out_dir):
    n, _, _, kind = MOTIONS[name]
    build_motion(name)
    layers = ['body', 'outfit'] if kind == 'out' else ['body']
    d = os.path.join(out_dir, name)
    os.makedirs(d, exist_ok=True)
    frames = FRAMES if FRAMES is not None else list(range(n))
    frames = [f for f in frames if f < n]
    for layer in layers:
        configure(kind, layer)
        scene.render.filepath = os.path.join(d, f'{layer}_###')
        if FRAMES is None:
            scene.frame_start, scene.frame_end = 0, n - 1
            bpy.ops.render.render(animation=True)
        else:
            for f in frames:
                scene.frame_start = scene.frame_end = f
                bpy.ops.render.render(animation=True)
        print(f'RENDERED {name}/{layer} frames={len(frames)}', flush=True)


def project_box(names):
    """Normalizirana škatla [x, y, w, h] (izhodišče zgoraj levo) delov v sličici 0 giba idle."""
    dg = bpy.context.evaluated_depsgraph_get()
    cam = CAMS['out']
    xs, ys = [], []
    for nm in names:
        o = bpy.data.objects[nm].evaluated_get(dg)
        mw = o.matrix_world
        if o.type == 'MESH':
            pts = [mw @ v.co for v in o.data.vertices]
        else:
            pts = [mw @ V(c) for c in o.bound_box]
        for w_ in pts:
            c = world_to_camera_view(scene, cam, w_)
            xs.append(c.x)
            ys.append(1 - c.y)
    x0, x1 = clamp01(min(xs)), clamp01(max(xs))
    y0, y1 = clamp01(min(ys)), clamp01(max(ys))
    return [round(x0, 3), round(y0, 3), round(x1 - x0, 3), round(y1 - y0, 3)]


def hitboxes():
    configure('out', 'outfit')
    build_motion('idle')
    scene.frame_set(0)
    head_names = ['head', 'face', 'mask-1', 'mask1', 'ear-1', 'ear1', 'cap', 'brim', 'pompom']
    return {
        'head': project_box(head_names),
        'nose': project_box(['muzzle', 'nose']),
        'belly': project_box(['belly']),
        'tail': project_box([r.name for r in tail_rings]),
    }


def write_manifest(out_dir, boxes):
    m = {
        'fps': FPS,
        'size': SIZE,
        'motions': {
            name: {'frames': n, 'loop': loop, 'pingPong': pp,
                   'layers': ['body', 'outfit'] if kind == 'out' else ['body']}
            for name, (n, loop, pp, kind) in MOTIONS.items()
        },
        # Nos ima prednost pred glavo (pravokotnika se prekrivata).
        'hitboxes': boxes,
    }
    with open(os.path.join(out_dir, 'manifest.json'), 'w') as fh:
        json.dump(m, fh, indent=2)
        fh.write('\n')


def preview(out_dir, dst_dir, specs):
    """Zloži body + outfit (če obstaja) na barvo neba in shrani PNG za pregled."""
    import numpy as np
    sky = np.array([int(SKY_NIGHT[i:i + 2], 16) / 255 for i in (1, 3, 5)] + [1.0])
    os.makedirs(dst_dir, exist_ok=True)
    for spec in specs.split(','):
        name, f = spec.split(':')
        acc = np.tile(sky, (SIZE * SIZE, 1))
        for layer in ('body', 'outfit'):
            path = os.path.abspath(os.path.join(out_dir, name, f'{layer}_{int(f):03d}.webp'))
            if not os.path.exists(path):
                continue
            img = bpy.data.images.load(path)
            px = np.array(img.pixels[:]).reshape(-1, 4)
            a = px[:, 3:4]
            acc[:, :3] = px[:, :3] * a + acc[:, :3] * (1 - a)
            bpy.data.images.remove(img)
        out = bpy.data.images.new(f'pv_{name}_{f}', SIZE, SIZE, alpha=True)
        out.pixels[:] = acc.ravel().tolist()
        out.filepath_raw = os.path.join(dst_dir, f't2-{name}-{f}.png')
        out.file_format = 'PNG'
        out.save()
        print('PREVIEW', out.filepath_raw)


if PREVIEW:
    preview(OUT, PREVIEW, ARGS[ARGS.index('--preview') + 2])
else:
    os.makedirs(OUT, exist_ok=True)
    write_manifest(OUT, hitboxes())
    for name in MOTIONS:
        if ONLY is None or name in ONLY:
            render_motion(name, OUT)
    print('DONE', OUT)
