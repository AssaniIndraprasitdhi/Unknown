"""UNKNOWN lobby base camp kit (L-06).

Run headless from the repo root:
  blender --background --factory-startup --python tools/blender/camp_kit.py -- .

Outputs:
  assets/blender/environment/camp/ENV_CAMP_KIT.blend  (editable source, assets laid out in a row)
  assets/exports/camp/<ASSET>.fbx                     (one per asset, pivot at base centre)
  assets/exports/camp/_preview.png                    (Workbench contact sheet)

Units: metres, Z up, front faces -Y. One object per material: <ASSET>_<Material>.
"""

import math
import os
import sys

import bmesh
import bpy
from mathutils import Euler, Matrix, Vector

MATERIALS = {
    "Metal": ((0.16, 0.17, 0.18, 1.0), 0.55, 0.9),
    "Paint": ((0.30, 0.31, 0.20, 1.0), 0.75, 0.15),
    "Hazard": ((0.78, 0.55, 0.06, 1.0), 0.6, 0.1),
    "Canvas": ((0.22, 0.24, 0.17, 1.0), 0.95, 0.0),
    "Concrete": ((0.36, 0.35, 0.33, 1.0), 0.95, 0.0),
    "Rubber": ((0.03, 0.03, 0.03, 1.0), 0.9, 0.0),
    "Wood": ((0.34, 0.25, 0.16, 1.0), 0.85, 0.0),
    "Glass": ((0.05, 0.07, 0.08, 1.0), 0.1, 0.0),
    "Lamp": ((1.0, 0.82, 0.55, 1.0), 0.3, 0.0),
    "Indicator": ((0.9, 0.12, 0.08, 1.0), 0.3, 0.0),
}
EMISSIVE = {"Lamp": 6.0, "Indicator": 3.0}


def make_materials():
    result = {}
    for name, (color, roughness, metallic) in MATERIALS.items():
        mat = bpy.data.materials.new(f"MAT_{name}")
        mat.diffuse_color = color
        mat.roughness = roughness
        mat.metallic = metallic
        if mat.node_tree is None:
            try:
                mat.use_nodes = True
            except AttributeError:
                pass
        bsdf = mat.node_tree.nodes.get("Principled BSDF") if mat.node_tree else None
        if bsdf:
            bsdf.inputs["Base Color"].default_value = color
            bsdf.inputs["Roughness"].default_value = roughness
            bsdf.inputs["Metallic"].default_value = metallic
            if name in EMISSIVE:
                bsdf.inputs["Emission Color"].default_value = color
                bsdf.inputs["Emission Strength"].default_value = EMISSIVE[name]
        result[name] = mat
    return result


class Asset:
    def __init__(self, name):
        self.name = name
        self.parts = {}

    def _bm(self, mat):
        if mat not in self.parts:
            self.parts[mat] = bmesh.new()
        return self.parts[mat]

    def box(self, mat, size, loc, rot=(0, 0, 0)):
        matrix = Matrix.Translation(loc) @ Euler(rot).to_matrix().to_4x4() @ Matrix.Diagonal((*size, 1.0))
        bmesh.ops.create_cube(self._bm(mat), size=1.0, matrix=matrix, calc_uvs=True)

    def cyl(self, mat, radius, depth, loc, rot=(0, 0, 0), segments=12):
        matrix = Matrix.Translation(loc) @ Euler(rot).to_matrix().to_4x4()
        bmesh.ops.create_cone(
            self._bm(mat),
            cap_ends=True,
            cap_tris=False,
            segments=segments,
            radius1=radius,
            radius2=radius,
            depth=depth,
            matrix=matrix,
            calc_uvs=True,
        )

    def rod(self, mat, radius, start, end, segments=8):
        a, b = Vector(start), Vector(end)
        direction = b - a
        rotation = Vector((0, 0, 1)).rotation_difference(direction.normalized()).to_euler()
        self.cyl(mat, radius, direction.length, (a + b) / 2, rotation, segments)

    def prism(self, mat, profile_xz, length, loc=(0, 0, 0), axis="Y"):
        bm = self._bm(mat)
        half = length / 2
        front, back = [], []
        for x, z in profile_xz:
            if axis == "Y":
                front.append(bm.verts.new(Vector(loc) + Vector((x, -half, z))))
                back.append(bm.verts.new(Vector(loc) + Vector((x, half, z))))
            else:
                front.append(bm.verts.new(Vector(loc) + Vector((-half, x, z))))
                back.append(bm.verts.new(Vector(loc) + Vector((half, x, z))))
        bm.faces.new(front)
        bm.faces.new(list(reversed(back)))
        count = len(profile_xz)
        for i in range(count):
            j = (i + 1) % count
            bm.faces.new((front[i], front[j], back[j], back[i]))

    def build(self, collection, materials):
        objects = []
        for mat, bm in self.parts.items():
            bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=0.0001)
            bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
            mesh = bpy.data.meshes.new(f"{self.name}_{mat}")
            bm.to_mesh(mesh)
            bm.free()
            obj = bpy.data.objects.new(f"{self.name}_{mat}", mesh)
            obj.data.materials.append(materials[mat])
            collection.objects.link(obj)
            objects.append(obj)
        return objects


def lift():
    a = Asset("ENV_CAMP_LIFT_A")
    w, h, post = 3.92, 3.64, 0.14
    e = w / 2 - post / 2
    a.box("Metal", (w, w, 0.15), (0, 0, 0.075))
    for x in (-e, e):
        for y in (-e, e):
            a.box("Paint", (post, post, h), (x, y, h / 2))
    for y in (-e, e):
        a.box("Paint", (w, post, post), (0, y, h - post / 2))
    for x in (-e, e):
        a.box("Paint", (post, w, post), (x, 0, h - post / 2))
    a.box("Hazard", (w, 0.2, 0.3), (0, -e, h - 0.15 - post))
    bars = 11
    for i in range(1, bars):
        t = -e + (2 * e) * i / bars
        a.box("Metal", (0.035, 0.035, h - 0.45), (t, e, (h - 0.45) / 2 + 0.3))
        a.box("Metal", (0.035, 0.035, h - 0.45), (-e, t, (h - 0.45) / 2 + 0.3))
        a.box("Metal", (0.035, 0.035, h - 0.45), (e, t, (h - 0.45) / 2 + 0.3))
    for z in (1.1, 2.3):
        a.box("Paint", (w, 0.08, 0.08), (0, e, z))
        a.box("Paint", (0.08, w, 0.08), (-e, 0, z))
        a.box("Paint", (0.08, w, 0.08), (e, 0, z))
    a.box("Hazard", (w, 0.04, 0.28), (0, e, 0.29))
    a.box("Hazard", (0.04, w, 0.28), (-e, 0, 0.29))
    a.box("Hazard", (0.04, w, 0.28), (e, 0, 0.29))
    a.box("Metal", (1.3, 0.9, 0.6), (0, 0.3, h + 0.3))
    a.cyl("Metal", 0.28, 1.1, (0, -0.35, h + 0.32), (0, math.pi / 2, 0), 16)
    a.rod("Metal", 0.02, (-0.3, -0.35, h + 0.05), (-0.3, -0.35, 0.3))
    a.rod("Metal", 0.02, (0.3, -0.35, h + 0.05), (0.3, -0.35, 0.3))
    a.box("Lamp", (0.3, 0.12, 0.12), (0, -e - 0.08, h - 0.45))
    return a


def shaft_rim():
    a = Asset("ENV_CAMP_SHAFTRIM_A")
    outer, inner, height = 5.6, 4.2, 0.3
    band = (outer - inner) / 2
    off = inner / 2 + band / 2
    a.box("Concrete", (outer, band, height), (0, -off, height / 2))
    a.box("Concrete", (outer, band, height), (0, off, height / 2))
    a.box("Concrete", (band, inner, height), (-off, 0, height / 2))
    a.box("Concrete", (band, inner, height), (off, 0, height / 2))
    a.box("Hazard", (inner, 0.12, 0.02), (0, -inner / 2 - 0.08, height + 0.01))
    return a


def tent():
    a = Asset("PROP_CAMP_TENT_A")
    w, d, wall, ridge, door = 5.0, 4.0, 1.7, 3.0, 1.3
    t = 0.04
    a.box("Canvas", (w, t, wall), (0, d / 2, wall / 2))
    a.box("Canvas", (t, d, wall), (-w / 2, 0, wall / 2))
    a.box("Canvas", (t, d, wall), (w / 2, 0, wall / 2))
    side = (w - door) / 2
    a.box("Canvas", (side, t, wall), (-(door / 2 + side / 2), -d / 2, wall / 2))
    a.box("Canvas", (side, t, wall), (door / 2 + side / 2, -d / 2, wall / 2))
    slope = math.atan2(ridge - wall, w / 2)
    roof_len = math.hypot(w / 2, ridge - wall) + 0.25
    for sign in (-1, 1):
        a.box(
            "Canvas",
            (roof_len, d + 0.4, t),
            (sign * w / 4, 0, (wall + ridge) / 2),
            (0, sign * slope, 0),
        )
    gable = [(-w / 2, wall), (w / 2, wall), (0, ridge)]
    a.prism("Canvas", gable, t, (0, d / 2, 0))
    a.prism("Canvas", [(-w / 2, wall), (-door / 2, wall), (0, ridge)], t, (0, -d / 2, 0))
    a.prism("Canvas", [(door / 2, wall), (w / 2, wall), (0, ridge)], t, (0, -d / 2, 0))
    a.box("Canvas", (door, t, 0.5), (0, -d / 2, wall - 0.25), (0.35, 0, 0))
    for y in (-d / 2, d / 2):
        a.rod("Metal", 0.03, (0, y, 0), (0, y, ridge))
    a.rod("Metal", 0.03, (0, -d / 2, ridge), (0, d / 2, ridge))
    for x in (-w / 2, w / 2):
        for y in (-d / 2, d / 2):
            a.rod("Metal", 0.025, (x, y, 0), (x, y, wall))
    return a


def floodlight():
    a = Asset("PROP_CAMP_FLOODLIGHT_A")
    mast = 4.4
    for i in range(3):
        angle = i * 2 * math.pi / 3 + math.pi / 2
        foot = (math.cos(angle) * 0.95, math.sin(angle) * 0.95, 0.02)
        a.rod("Metal", 0.035, foot, (0, 0, 1.3))
        a.box("Rubber", (0.14, 0.14, 0.04), foot)
    a.rod("Metal", 0.055, (0, 0, 0.9), (0, 0, mast), 12)
    a.box("Metal", (1.5, 0.08, 0.08), (0, 0, mast))
    for x in (-0.45, 0.45):
        tilt = (math.radians(-35), 0, 0)
        a.box("Paint", (0.6, 0.28, 0.45), (x, -0.12, mast + 0.05), tilt)
        a.box("Lamp", (0.5, 0.02, 0.36), (x, -0.27, mast - 0.03), tilt)
    a.box("Paint", (0.4, 0.3, 0.25), (0, 0.15, 1.0))
    return a


def truck():
    a = Asset("PROP_CAMP_TRUCK_A")
    length, width = 6.4, 2.4
    a.box("Metal", (width - 0.3, length - 0.4, 0.35), (0, 0, 0.75))
    cab_y = -length / 2 + 1.1
    a.box("Paint", (width, 2.0, 1.5), (0, cab_y, 1.65))
    a.box("Paint", (width, 1.2, 0.6), (0, -length / 2 + 0.6, 1.2))
    a.box("Glass", (width - 0.2, 0.06, 0.6), (0, cab_y - 1.0, 2.05), (math.radians(12), 0, 0))
    for x in (-width / 2 - 0.01, width / 2 + 0.01):
        a.box("Glass", (0.04, 1.0, 0.5), (x, cab_y - 0.1, 2.05))
    bed_y = cab_y + 1.0 + 1.7
    a.box("Paint", (width, 3.4, 0.15), (0, bed_y, 1.0))
    a.box("Paint", (0.08, 3.4, 0.7), (-width / 2 + 0.04, bed_y, 1.42))
    a.box("Paint", (0.08, 3.4, 0.7), (width / 2 - 0.04, bed_y, 1.42))
    a.box("Paint", (width, 0.08, 0.7), (0, bed_y + 1.66, 1.42))
    a.box("Canvas", (width - 0.1, 3.3, 0.06), (0, bed_y, 2.45))
    for y in (bed_y - 1.6, bed_y, bed_y + 1.6):
        a.rod("Metal", 0.03, (-width / 2 + 0.05, y, 1.75), (-width / 2 + 0.05, y, 2.42))
        a.rod("Metal", 0.03, (width / 2 - 0.05, y, 1.75), (width / 2 - 0.05, y, 2.42))
    for y in (-length / 2 + 1.0, length / 2 - 1.9, length / 2 - 0.9):
        for x in (-width / 2 + 0.2, width / 2 - 0.2):
            a.cyl("Rubber", 0.5, 0.36, (x, y, 0.5), (0, math.pi / 2, 0), 16)
    for x in (-0.8, 0.8):
        a.box("Lamp", (0.25, 0.04, 0.18), (x, -length / 2 - 0.01, 1.25))
    a.box("Metal", (width + 0.1, 0.15, 0.25), (0, -length / 2 - 0.05, 0.85))
    return a


def generator():
    a = Asset("PROP_CAMP_GENERATOR_A")
    a.box("Paint", (1.6, 0.9, 0.85), (0, 0, 0.6))
    for y in (-0.38, 0.38):
        a.box("Metal", (1.8, 0.1, 0.12), (0, y, 0.06))
    for x in (-0.82, 0.82):
        for y in (-0.42, 0.42):
            a.box("Metal", (0.06, 0.06, 0.95), (x, y, 0.6))
    a.box("Metal", (0.5, 0.02, 0.35), (-0.45, -0.46, 0.7))
    a.box("Indicator", (0.05, 0.02, 0.05), (-0.3, -0.48, 0.8))
    a.rod("Metal", 0.05, (0.55, 0.2, 1.0), (0.55, 0.2, 1.45))
    a.box("Hazard", (1.6, 0.02, 0.08), (0, -0.46, 0.95))
    return a


def crate():
    a = Asset("PROP_CAMP_CRATE_A")
    a.box("Paint", (1.2, 0.8, 0.75), (0, 0, 0.375))
    a.box("Paint", (1.24, 0.84, 0.08), (0, 0, 0.79))
    for x in (-0.4, 0.4):
        a.box("Metal", (0.06, 0.82, 0.77), (x, 0, 0.385))
    for x in (-0.62, 0.62):
        a.box("Metal", (0.04, 0.3, 0.06), (x, 0, 0.55))
    return a


def barrier():
    a = Asset("PROP_CAMP_BARRIER_A")
    profile = [(-0.3, 0), (0.3, 0), (0.3, 0.08), (0.12, 0.3), (0.1, 0.8), (-0.1, 0.8), (-0.12, 0.3), (-0.3, 0.08)]
    a.prism("Concrete", profile, 2.0, axis="X")
    a.prism("Hazard", [(-0.112, 0.5), (-0.105, 0.5), (-0.102, 0.65), (-0.109, 0.65)], 2.0, axis="X")
    return a


def table():
    a = Asset("PROP_CAMP_TABLE_A")
    a.box("Paint", (1.9, 0.8, 0.04), (0, 0, 0.74))
    for x in (-0.85, 0.85):
        a.rod("Metal", 0.02, (x, -0.33, 0), (x, 0.33, 0.72))
        a.rod("Metal", 0.02, (x, 0.33, 0), (x, -0.33, 0.72))
    a.box("Wood", (1.1, 0.7, 0.01), (0.2, 0.02, 0.765))
    return a


def radio():
    a = Asset("PROP_CAMP_RADIO_A")
    a.box("Paint", (0.5, 0.32, 0.3), (0, 0, 0.15))
    a.box("Metal", (0.44, 0.02, 0.22), (0, -0.165, 0.16))
    for x in (-0.12, 0.0, 0.12):
        a.cyl("Rubber", 0.025, 0.03, (x, -0.185, 0.1), (math.pi / 2, 0, 0), 10)
    a.box("Indicator", (0.03, 0.01, 0.03), (0.18, -0.18, 0.24))
    a.box("Glass", (0.16, 0.01, 0.06), (-0.08, -0.18, 0.22))
    a.rod("Metal", 0.006, (0.2, 0.1, 0.3), (0.26, 0.12, 1.25), 6)
    return a


BUILDERS = [lift, shaft_rim, tent, floodlight, truck, generator, crate, barrier, table, radio]


def export_fbx(objects, path):
    bpy.ops.object.select_all(action="DESELECT")
    for obj in objects:
        obj.select_set(True)
    bpy.context.view_layer.objects.active = objects[0]
    bpy.ops.export_scene.fbx(
        filepath=path,
        use_selection=True,
        object_types={"MESH"},
        apply_unit_scale=True,
        apply_scale_options="FBX_SCALE_UNITS",
        axis_forward="-Z",
        axis_up="Y",
        mesh_smooth_type="FACE",
        add_leaf_bones=False,
        bake_anim=False,
    )


def bounds(objects):
    lo = Vector((math.inf,) * 3)
    hi = Vector((-math.inf,) * 3)
    for obj in objects:
        for corner in obj.bound_box:
            world = obj.matrix_world @ Vector(corner)
            lo = Vector(map(min, lo, world))
            hi = Vector(map(max, hi, world))
    return lo, hi


def render_preview(path, objects):
    scene = bpy.context.scene
    scene.render.engine = "BLENDER_WORKBENCH"
    scene.display.shading.light = "STUDIO"
    scene.display.shading.color_type = "MATERIAL"
    scene.display.shading.show_shadows = True
    scene.display.shading.show_cavity = True
    scene.render.resolution_x = 1920
    scene.render.resolution_y = 900
    scene.render.film_transparent = False
    world = bpy.data.worlds.new("Preview")
    world.color = (0.08, 0.09, 0.1)
    scene.world = world

    lo, hi = bounds(objects)
    centre = (lo + hi) / 2
    span = max(hi.x - lo.x, hi.y - lo.y)
    cam_data = bpy.data.cameras.new("PreviewCamera")
    cam_data.type = "ORTHO"
    cam_data.ortho_scale = span * 1.08
    cam = bpy.data.objects.new("PreviewCamera", cam_data)
    scene.collection.objects.link(cam)
    direction = Vector((0.35, -1.0, 0.55)).normalized()
    cam.location = centre + direction * span
    cam.rotation_euler = (centre - cam.location).to_track_quat("-Z", "Y").to_euler()
    scene.camera = cam
    scene.render.filepath = path
    bpy.ops.render.render(write_still=True)


def main():
    repo = os.path.abspath(sys.argv[sys.argv.index("--") + 1] if "--" in sys.argv else ".")
    blend_dir = os.path.join(repo, "assets", "blender", "environment", "camp")
    export_dir = os.path.join(repo, "assets", "exports", "camp")
    os.makedirs(blend_dir, exist_ok=True)
    os.makedirs(export_dir, exist_ok=True)

    bpy.ops.wm.read_factory_settings(use_empty=True)
    scene = bpy.context.scene
    scene.unit_settings.system = "METRIC"
    scene.unit_settings.scale_length = 1.0
    materials = make_materials()

    cursor_x = 0.0
    everything = []
    for builder in BUILDERS:
        asset = builder()
        collection = bpy.data.collections.new(asset.name)
        scene.collection.children.link(collection)
        objects = asset.build(collection, materials)
        export_fbx(objects, os.path.join(export_dir, f"{asset.name}.fbx"))

        lo, hi = bounds(objects)
        width = hi.x - lo.x
        offset = cursor_x - lo.x
        for obj in objects:
            obj.location.x += offset
        cursor_x += width + 1.5
        everything.extend(objects)

        tris = sum(len(p.vertices) - 2 for obj in objects for p in obj.data.polygons)
        size = hi - lo
        print(f"ASSET {asset.name}: {len(objects)} objects, ~{tris} tris, size {size.x:.2f} x {size.y:.2f} x {size.z:.2f} m")

    render_preview(os.path.join(export_dir, "_preview.png"), everything)
    bpy.ops.wm.save_as_mainfile(filepath=os.path.join(blend_dir, "ENV_CAMP_KIT.blend"), compress=True)
    print(f"CAMP KIT OK: {len(BUILDERS)} assets -> {export_dir}")


if __name__ == "__main__":
    main()
