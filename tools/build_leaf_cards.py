"""Renders leafy branches (colour + normal) from scanned plants into a 2x2 atlas for treetops.
python3 tools/build_leaf_cards.py <folder with source models>"""
import bpy, sys, os, math, random
from mathutils import Vector, Matrix
src = sys.argv[1]; out = os.path.join(os.path.dirname(os.path.dirname(os.path.abspath(__file__))), "assets/trees")
SIZE = 2048

def reset():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    s = bpy.context.scene
    s.render.engine = "CYCLES"; s.cycles.device = "CPU"; s.cycles.samples = 12; s.cycles.use_denoising = False
    s.cycles.max_bounces = 0; s.cycles.transparent_max_bounces = 32
    s.render.film_transparent = True; s.render.resolution_x = s.render.resolution_y = SIZE
    s.render.image_settings.file_format = "PNG"; s.render.image_settings.color_mode = "RGBA"
    s.view_settings.view_transform = "Standard"
    return s

def flat(mat, normal):
    nt = mat.node_tree; bsdf = next(n for n in nt.nodes if n.type == "BSDF_PRINCIPLED"); outn = next(n for n in nt.nodes if n.type == "OUTPUT_MATERIAL")
    em = nt.nodes.new("ShaderNodeEmission")
    if normal:
        geo = nt.nodes.new("ShaderNodeNewGeometry"); add = nt.nodes.new("ShaderNodeVectorMath"); add.operation = "MULTIPLY_ADD"
        add.inputs[1].default_value = (.5, .5, .5); add.inputs[2].default_value = (.5, .5, .5)
        nt.links.new(geo.outputs["Normal"], add.inputs[0]); nt.links.new(add.outputs[0], em.inputs[0])
    elif bsdf.inputs["Base Color"].links: nt.links.new(bsdf.inputs["Base Color"].links[0].from_socket, em.inputs[0])
    tr = nt.nodes.new("ShaderNodeBsdfTransparent"); mix = nt.nodes.new("ShaderNodeMixShader")
    if bsdf.inputs["Alpha"].links: nt.links.new(bsdf.inputs["Alpha"].links[0].from_socket, mix.inputs[0])
    else: mix.inputs[0].default_value = 1
    nt.links.new(tr.outputs[0], mix.inputs[1]); nt.links.new(em.outputs[0], mix.inputs[2]); nt.links.new(mix.outputs[0], outn.inputs[0])

def run(normal):
    s = reset(); random.seed(4)
    if normal: s.view_settings.view_transform = "Raw"
    sets = {}
    for name in ("pachira_aquatica_01",):
        before = set(bpy.data.objects)
        bpy.ops.import_scene.gltf(filepath=f"{src}/{name}/{name}.gltf")
        sets[name] = [o for o in bpy.data.objects if o not in before and o.type == "MESH" and "bark" not in o.name]
    for m in bpy.data.materials:
        if m.node_tree and any(n.type == "BSDF_PRINCIPLED" for n in m.node_tree.nodes): flat(m, normal)
    col = bpy.data.collections.new("cards"); s.collection.children.link(col)
    kinds = [("pachira_aquatica_01", 9, .95), ("pachira_aquatica_01", 16, .7), ("pachira_aquatica_01", 6, .8), ("pachira_aquatica_01", 26, .48)]
    for q, (name, n, scale) in enumerate(kinds):
        cx, cy = (q % 2) * 2 - 1, 1 - (q // 2) * 2
        for i in range(n):
            o = random.choice(sets[name]); c = bpy.data.objects.new("c", o.data); col.objects.link(c)
            vs = [Vector(v) for v in o.bound_box]; size = max((max(v[k] for v in vs) - min(v[k] for v in vs)) for k in range(3))
            mid = sum(vs, Vector()) / 8
            f = scale * random.uniform(.8, 1.15) / size * 1.15
            a = i / n * math.tau + random.uniform(-.35, .35); r = random.uniform(.25, .62) if i else 0
            tilt = random.uniform(.3, 1.1)
            c.matrix_world = Matrix.Translation((cx + math.cos(a) * r, cy + math.sin(a) * r, i * .03)) @ Matrix.Rotation(a - math.pi / 2, 4, "Z") @ Matrix.Rotation(-tilt, 4, "X") @ Matrix.Scale(f, 4) @ Matrix.Translation(-mid)
    for l in sets.values():
        for o in l: o.hide_render = True
    for o in bpy.data.objects:
        if o.type == "MESH" and o.name not in col.objects: o.hide_render = True
    cam = bpy.data.objects.new("cam", bpy.data.cameras.new("cam")); s.collection.objects.link(cam); s.camera = cam
    cam.data.type = "ORTHO"; cam.data.ortho_scale = 4; cam.location = (0, 0, 10)
    s.render.filepath = f"{out}/leaf_cards_{'normal' if normal else 'color'}.png"; bpy.ops.render.render(write_still=True)
run(False); run(True)

# spread leaf colour into the empty pixels so distant leaves have no dark edges
import numpy as np
from skimage import io
from scipy import ndimage
for n in ("color", "normal"):
    im = io.imread(f"{out}/leaf_cards_{n}.png"); a = im[..., 3]
    idx = ndimage.distance_transform_edt(a < 128, return_distances=False, return_indices=True)
    rgb = im[..., :3][tuple(idx)]
    io.imsave(f"{out}/leaf_cards_{n}.png", np.dstack([rgb, a]) if n == "color" else rgb, check_contrast=False)
