"""Render a Blender effect for Stickframe's FX clip import (#213, docs/fx/pipeline.md).

Renders the open scene from an orthographic side camera on a transparent film into an EXR
sequence (premultiplied RGBA, half float) plus meta.json, so Stickframe can place the frames
on the character and turn them into flat pixel bands at bake.

  blender -b Fulgur_Soft.blend -P render.py -- out=<dir> [colour=purple|blue|white|...|r,g,b]
      [ppm=80] [width=16] [height=12] [ground=2] [pitch=0] [yaw=0] [start=] [end=]
      [samples=32] [floor=0] [anchor=0,0,0]

or from Blender's Python: exec(open(P).read(), ns); ns["render"](out=..., colour=...).
"""
import bpy, colorsys, json, math, os, sys
from mathutils import Euler, Vector

PRESETS = {
    "purple": (0.55, 0.35, 1.0), "violet": (0.62, 0.45, 1.0), "blue": (0.25, 0.5, 1.0),
    "white": (0.85, 0.9, 1.0), "cyan": (0.2, 0.9, 1.0), "yellow": (1.0, 0.85, 0.2),
    "red": (1.0, 0.2, 0.15), "green": (0.3, 1.0, 0.35), "orange": (1.0, 0.5, 0.1),
}
REFERENCE_MATERIAL = "Arc • iris"  # the scene's own main colour; other colours keep their offset to it
FLOOR_NAMES = ("Grid",)


def _emission_nodes(mat):
    if not mat or not mat.use_nodes:
        return []
    return [n for n in mat.node_tree.nodes if n.type == 'EMISSION']


def _hue_of(rgb):
    return colorsys.rgb_to_hsv(*rgb)


def recolour(target):
    """Rotate the hue of every emission colour so the reference material gets the target hue;
    near-grey colours (white cores, dark debris) keep theirs. Saturation follows the target."""
    ref = None
    m = bpy.data.materials.get(REFERENCE_MATERIAL)
    for n in _emission_nodes(m):
        ref = tuple(n.inputs["Color"].default_value[:3])
    if ref is None:
        return
    rh, rs, _ = _hue_of(ref)
    th, ts, _ = _hue_of(target)
    for mat in bpy.data.materials:
        for n in _emission_nodes(mat):
            c = n.inputs["Color"].default_value
            if "orig" not in n:
                n["orig"] = list(c[:3])
            h, s, v = _hue_of(tuple(n["orig"]))
            if s < 0.12:
                continue
            s2 = min(1.0, s * (ts / max(rs, 1e-3)))
            r, g, b = colorsys.hsv_to_rgb((h - rh + th) % 1.0, s2, v)
            c[0], c[1], c[2] = r, g, b


def side_camera(sc, width, height, ground, pitch, yaw, anchor):
    cam = bpy.data.objects.get("SF side camera")
    if cam is None:
        cam = bpy.data.objects.new("SF side camera", bpy.data.cameras.new("SF side camera"))
        sc.collection.objects.link(cam)
    cam.data.type = 'ORTHO'
    cam.data.ortho_scale = max(width, height)
    cam.data.clip_start = 0.1
    cam.data.clip_end = 500.0
    # Blender camera looks down -Z; a side view looks along +Y (x right, z up), tilted by pitch.
    cam.rotation_mode = 'XYZ'
    cam.rotation_euler = Euler((math.radians(90.0 - pitch), 0.0, math.radians(yaw)), 'XYZ')
    centre = Vector(anchor) + Vector((0.0, 0.0, height * 0.5 - ground))
    back = cam.rotation_euler.to_matrix() @ Vector((0.0, 0.0, 1.0))
    cam.location = centre + back * 100.0
    sc.camera = cam
    return cam


def render(out, colour="purple", ppm=80.0, width=16.0, height=12.0, ground=2.0, pitch=0.0, yaw=0.0,
           start=None, end=None, samples=32, floor=False, anchor=(0.0, 0.0, 0.0), device="GPU"):
    sc = bpy.context.scene
    if isinstance(colour, str) and "," in colour:
        target = tuple(float(v) for v in colour.split(","))
    else:
        target = PRESETS[colour]
    recolour(target)
    for o in sc.objects:
        if o.type == 'MESH' and o.name.startswith(FLOOR_NAMES):
            o.hide_render = not floor
    side_camera(sc, width, height, ground, pitch, yaw, anchor)
    r = sc.render
    r.resolution_x = int(round(width * ppm))
    r.resolution_y = int(round(height * ppm))
    r.resolution_percentage = 100
    r.film_transparent = True
    r.image_settings.file_format = 'OPEN_EXR'
    r.image_settings.color_depth = '16'
    r.image_settings.exr_codec = 'ZIP'  # Godot's EXR loader (tinyexr) can't read DWAA
    r.image_settings.color_mode = 'RGBA'
    sc.view_settings.view_transform = 'Standard'
    if r.engine == 'CYCLES':
        sc.cycles.samples = int(samples)
        sc.cycles.device = device
    f0 = int(start) if start is not None else sc.frame_start
    f1 = int(end) if end is not None else sc.frame_end
    os.makedirs(out, exist_ok=True)
    meta = {
        "format": "stickframe-fx-clip/1", "fps": sc.render.fps, "frames": f1 - f0 + 1,
        "first": f0, "file_pattern": "%04d.exr", "premultiplied": True,
        "pixels_per_metre": ppm, "size": [r.resolution_x, r.resolution_y],
        "anchor_px": [width * 0.5 * ppm, (height - ground) * ppm],
        "pitch_degrees": pitch, "yaw_degrees": yaw, "colour": list(target),
        "source": os.path.basename(bpy.data.filepath),
    }
    with open(os.path.join(out, "meta.json"), "w") as fh:
        json.dump(meta, fh, indent=1)
    for f in range(f0, f1 + 1):
        sc.frame_set(f)
        r.filepath = os.path.join(out, "%04d.exr" % (f - f0))
        bpy.ops.render.render(write_still=True)
    return meta


if __name__ == "__main__" and "--" in sys.argv:
    kw = {}
    for a in sys.argv[sys.argv.index("--") + 1:]:
        k, _, v = a.partition("=")
        kw[k] = v
    for k in ("ppm", "width", "height", "ground", "pitch", "yaw"):
        if k in kw:
            kw[k] = float(kw[k])
    if "floor" in kw:
        kw["floor"] = kw["floor"] not in ("0", "false", "")
    if "anchor" in kw:
        kw["anchor"] = tuple(float(v) for v in kw["anchor"].split(","))
    render(**kw)
