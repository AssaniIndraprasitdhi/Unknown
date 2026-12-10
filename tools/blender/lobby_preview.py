"""UNKNOWN lobby hall preview (L-06).

Renders the generated hall in Blender EEVEE from build/lobby_hall.json (written by `lune run tools/scene/build`),
so the preview always matches the scene Rojo syncs. Run headless from the repo root:
  blender --background --factory-startup --python tools/blender/lobby_preview.py -- . [--quick] [--shot=N]

Outputs:
  assets/exports/lobby/_hall_spawn.jpg, _hall_lifts.jpg, _hall_leaderboard.jpg, _hall_archive.jpg, _hall_overview.jpg
  build/LOBBY_PREVIEW.blend

Roblox studs map to Blender metres with 1 stud = 0.28 m and axes (x, y, z) -> (-x, z, y).
SurfaceGui text is drawn with Blender's default font and panels without rounded corners; a compositor bloom
stands in for Roblox's BloomEffect. The player figure exists only in the preview.
"""

import json
import math
import os
import sys

import bmesh
import bpy
from mathutils import Matrix, Vector

S = 0.28
P = Matrix(((-1, 0, 0), (0, 0, 1), (0, 1, 0)))

FACES = {
    "Front": ((0, 0, -1), (-1, 0, 0)),
    "Back": ((0, 0, 1), (1, 0, 0)),
    "Left": ((-1, 0, 0), (0, 0, 1)),
    "Right": ((1, 0, 0), (0, 0, -1)),
    "Top": ((0, 1, 0), (1, 0, 0)),
    "Bottom": ((0, -1, 0), (1, 0, 0)),
}

SURFACE = {
    "Neon": (0.4, 0.0),
    "Metal": (0.45, 0.8),
    "DiamondPlate": (0.5, 0.7),
    "Concrete": (0.9, 0.0),
    "SmoothPlastic": (0.35, 0.0),
    "Plastic": (0.5, 0.0),
    "Fabric": (0.95, 0.0),
}

CUTAWAY = {"Ceiling", "CeilingPanel", "LightBezel", "LightPanel"}

SHOTS = [
    {"file": "_hall_spawn.jpg", "camera": (5, 7, -20), "target": (0, 8, 44), "fov": 62, "player": True, "exposure": 0.0},
    {"file": "_hall_lifts.jpg", "camera": (26, 6, 20), "target": (4, 8, 48), "fov": 60, "player": True, "exposure": 0.0},
    {"file": "_hall_leaderboard.jpg", "camera": (-20, 9, -14), "target": (60, 10, 18), "fov": 60, "player": True, "exposure": 0.0},
    {"file": "_hall_archive.jpg", "camera": (20, 9, -16), "target": (-60, 9, 16), "fov": 60, "player": True, "exposure": 0.0},
    {"file": "_hall_overview.jpg", "camera": (70, 90, -70), "target": (0, 0, 18), "fov": 48, "player": False, "exposure": 0.3, "cutaway": True},
]

ALIGN = {"Left": ("LEFT", 0.0), "Center": ("CENTER", 0.5), "Right": ("RIGHT", 1.0)}


def srgb(color):
    return tuple(c**2.2 for c in color)


def to_blender(point):
    return (P @ Vector(point)) * S


def host_matrix(components):
    x, y, z, r00, r01, r02, r10, r11, r12, r20, r21, r22 = components
    rotation = Matrix(((r00, r01, r02), (r10, r11, r12), (r20, r21, r22)))
    return Matrix.Translation(to_blender((x, y, z))) @ (P @ rotation * S).to_4x4()


def set_attr(target, name, value):
    if not hasattr(target, name):
        print(f"PREVIEW missing {type(target).__name__}.{name}")
        return
    try:
        setattr(target, name, value)
    except (TypeError, ValueError, AttributeError) as error:
        print(f"PREVIEW skip {type(target).__name__}.{name}: {error}")


def new_material(name, color, roughness, metallic=0.0, emission=0.0, alpha=1.0):
    mat = bpy.data.materials.new(name)
    if mat.node_tree is None:
        set_attr(mat, "use_nodes", True)
    bsdf = mat.node_tree.nodes.get("Principled BSDF")
    bsdf.inputs["Base Color"].default_value = (*color, 1.0)
    bsdf.inputs["Roughness"].default_value = roughness
    bsdf.inputs["Metallic"].default_value = metallic
    if emission > 0:
        bsdf.inputs["Emission Color"].default_value = (*color, 1.0)
        bsdf.inputs["Emission Strength"].default_value = emission
    if alpha < 1:
        bsdf.inputs["Alpha"].default_value = alpha
        set_attr(mat, "surface_render_method", "BLENDED")
    return mat


class Library:
    def __init__(self):
        self.meshes = {}
        self.materials = {}

    def mesh(self, shape, size):
        key = (shape, *(round(v, 3) for v in size))
        if key not in self.meshes:
            bm = bmesh.new()
            sx, sy, sz = size
            if shape == "Cylinder":
                matrix = Matrix.Rotation(math.radians(90), 4, "Y")
                radius = min(sy, sz) / 2
                bmesh.ops.create_cone(bm, cap_ends=True, segments=24, radius1=radius, radius2=radius, depth=sx, matrix=matrix)
            elif shape == "Ball":
                bmesh.ops.create_uvsphere(bm, u_segments=16, v_segments=10, radius=min(size) / 2)
            else:
                bmesh.ops.create_cube(bm, size=1.0, matrix=Matrix.Diagonal((sx, sy, sz, 1.0)))
            mesh = bpy.data.meshes.new(f"{shape}_{len(self.meshes)}")
            bm.to_mesh(mesh)
            bm.free()
            self.meshes[key] = mesh
        return self.meshes[key]

    def material(self, kind, color, transparency):
        key = (kind, *(round(c, 3) for c in color), round(transparency, 2))
        if key not in self.materials:
            roughness, metallic = SURFACE.get(kind, (0.5, 0.0))
            emission = 4.0 if kind == "Neon" else 0.0
            self.materials[key] = new_material(
                f"MAT_{kind}_{len(self.materials)}", srgb(color), roughness, metallic, emission, 1.0 - transparency
            )
        return self.materials[key]

    def gui_material(self, color, transparency=0.0):
        key = ("Gui", *(round(c, 3) for c in color), round(transparency, 2))
        if key not in self.materials:
            self.materials[key] = new_material(
                f"MAT_Gui_{len(self.materials)}", srgb(color), 0.5, 0.0, 1.2, 1.0 - transparency
            )
        return self.materials[key]


def face_frame(face, size):
    normal, right = (Vector(v) for v in FACES[face])
    up = normal.cross(right)
    half = Vector(size) / 2
    depth = abs(normal.dot(half))
    width = abs(right.x) * size[0] + abs(right.y) * size[1] + abs(right.z) * size[2]
    height = abs(up.x) * size[0] + abs(up.y) * size[1] + abs(up.z) * size[2]
    return normal, right, up, depth, width, height


def build_parts(collection, library, parts):
    objects = []
    for entry in parts:
        obj = bpy.data.objects.new(entry["name"], library.mesh(entry["shape"], entry["size"]))
        obj.matrix_world = host_matrix(entry["cframe"])
        if not obj.data.materials:
            obj.data.materials.append(None)
        obj.material_slots[0].link = "OBJECT"
        obj.material_slots[0].material = library.material(entry["material"], entry["color"], entry["transparency"])
        collection.objects.link(obj)
        objects.append(obj)
    return objects


def build_lights(collection, lights):
    for index, entry in enumerate(lights):
        matrix = host_matrix(entry["cframe"])
        location = matrix.to_translation()
        rotation = matrix.to_3x3().normalized()
        color = srgb(entry["color"])
        reach = entry["range"] ** 2
        kind = entry["class"]
        if kind == "PointLight":
            data = bpy.data.lights.new(f"Point_{index}", "POINT")
            data.energy = entry["brightness"] * reach * 0.5
            set_attr(data, "shadow_soft_size", 0.1)
            obj = bpy.data.objects.new(data.name, data)
            obj.location = location
        else:
            normal, right, up, depth, width, height = face_frame(entry["face"], entry["size"])
            direction = (rotation @ normal).normalized()
            if kind == "SpotLight":
                data = bpy.data.lights.new(f"Spot_{index}", "SPOT")
                data.spot_size = math.radians(entry["angle"])
                data.spot_blend = 0.4
                data.energy = entry["brightness"] * reach * 0.5
            else:
                data = bpy.data.lights.new(f"Area_{index}", "AREA")
                data.shape = "RECTANGLE"
                data.size = width * S
                data.size_y = height * S
                set_attr(data, "spread", math.radians(min(entry["angle"], 180)))
                data.energy = entry["brightness"] * reach * 0.6
            obj = bpy.data.objects.new(data.name, data)
            obj.location = location + direction * (depth * S + 0.02)
            axis_x = (rotation @ right).normalized()
            axis_z = -direction
            axis_y = axis_z.cross(axis_x)
            obj.rotation_euler = Matrix((axis_x, axis_y, axis_z)).transposed().to_euler()
        data.color = color
        set_attr(data, "use_shadow", entry["shadows"])
        set_attr(data, "use_custom_distance", True)
        set_attr(data, "cutoff_distance", entry["range"] * S)
        collection.objects.link(obj)


def gui_matrix(entry, offset, anchor_x=0.5):
    """Matrix for a point on a SurfaceGui face: anchor_x picks the left, centre or right of the element box."""
    normal, right, up, depth, width, height = face_frame(entry["face"], entry["size"])
    (px, py), (ex, ey) = entry["position"], entry["extent"]
    u = (px + ex * anchor_x - 0.5) * width
    v = (0.5 - (py + ey / 2)) * height
    local = normal * (depth + offset) + right * u + up * v
    axes = Matrix((right, up, normal)).transposed()
    return host_matrix(entry["cframe"]) @ Matrix.Translation(local) @ axes.to_4x4(), ex * width, ey * height


def build_panels(collection, library, panels):
    layers = {}
    for index, entry in enumerate(panels):
        key = (entry["face"], *entry["cframe"][:3])
        layer = layers.get(key, 0)
        layers[key] = layer + 1
        matrix, width, height = gui_matrix(entry, 0.008 + layer * 0.0008)
        pieces = []
        if entry["transparency"] < 1:
            pieces.append(((0, 0), (width, height), library.gui_material(entry["fill"], entry["transparency"])))
        if entry.get("stroke"):
            t = entry["thickness"]
            stroke = library.gui_material(entry["stroke"])
            pieces += [
                ((0, (height + t) / 2), (width + 2 * t, t), stroke),
                ((0, -(height + t) / 2), (width + 2 * t, t), stroke),
                (((width + t) / 2, 0), (t, height), stroke),
                ((-(width + t) / 2, 0), (t, height), stroke),
            ]
        for (x, y), (w, h), material in pieces:
            obj = bpy.data.objects.new(f"Panel_{index}", library.mesh("Block", (w, h, 0.002)))
            obj.matrix_world = matrix @ Matrix.Translation((x, y, 0))
            if not obj.data.materials:
                obj.data.materials.append(None)
            obj.material_slots[0].link = "OBJECT"
            obj.material_slots[0].material = material
            collection.objects.link(obj)


def build_texts(collection, library, texts):
    for index, entry in enumerate(texts):
        align, anchor_x = ALIGN.get(entry.get("align"), ALIGN["Center"])
        matrix, box_width, box_height = gui_matrix(entry, 0.03, anchor_x)
        curve = bpy.data.curves.new(f"Text_{index}", "FONT")
        curve.body = entry["text"]
        curve.align_x = align
        curve.align_y = "CENTER"
        curve.size = min(box_height * 0.8, box_width / (0.62 * max(len(entry["text"]), 1)))
        curve.materials.append(library.gui_material(entry["color"]))
        obj = bpy.data.objects.new(curve.name, curve)
        obj.matrix_world = matrix
        collection.objects.link(obj)


def build_player(collection, library):
    jacket = library.material("Fabric", (0.2, 0.22, 0.17), 0)
    trousers = library.material("Fabric", (0.11, 0.11, 0.13), 0)
    skin = library.material("SmoothPlastic", (0.77, 0.59, 0.47), 0)
    stripe = library.material("SmoothPlastic", (0.84, 0.63, 0.09), 0)
    pieces = [
        ((-0.5, 1, 0), (1, 2, 1), trousers),
        ((0.5, 1, 0), (1, 2, 1), trousers),
        ((0, 3, 0), (2, 2, 1), jacket),
        ((-1.5, 3, 0), (1, 2, 1), jacket),
        ((1.5, 3, 0), (1, 2, 1), jacket),
        ((0, 4.6, 0), (1.1, 1.1, 1.1), skin),
        ((0, 3.2, 0.8), (1.5, 1.6, 0.6), jacket),
        ((0, 3.3, 1.12), (1.6, 0.22, 0.05), stripe),
    ]
    root = bpy.data.objects.new("PreviewPlayer", None)
    collection.objects.link(root)
    for offset, size, material in pieces:
        obj = bpy.data.objects.new("PlayerPart", library.mesh("Block", size))
        if not obj.data.materials:
            obj.data.materials.append(None)
        obj.material_slots[0].link = "OBJECT"
        obj.material_slots[0].material = material
        obj.parent = root
        obj.matrix_parent_inverse = Matrix.Identity(4)
        obj.location = Vector(offset)
        collection.objects.link(obj)
    return root


def setup_scene(scene, lighting):
    world = bpy.data.worlds.new("Hall")
    if world.node_tree is None:
        set_attr(world, "use_nodes", True)
    background = world.node_tree.nodes.get("Background")
    background.inputs["Color"].default_value = (*srgb(lighting["$properties"]["Ambient"]), 1.0)
    scene.world = world

    scene.render.engine = "BLENDER_EEVEE"
    scene.render.resolution_x = 1920
    scene.render.resolution_y = 1080
    scene.render.image_settings.file_format = "JPEG"
    scene.render.image_settings.quality = 90
    eevee = scene.eevee
    set_attr(eevee, "taa_render_samples", 64)
    set_attr(eevee, "use_raytracing", True)
    set_attr(eevee, "use_shadows", True)
    set_attr(scene.view_settings, "view_transform", "AgX")
    set_attr(scene.view_settings, "look", "AgX - Medium High Contrast")
    if "--quick" in sys.argv:
        scene.render.resolution_percentage = 50
        set_attr(eevee, "taa_render_samples", 16)
    add_bloom(scene, lighting["Bloom"]["$properties"])


def add_bloom(scene, bloom):
    try:
        tree = bpy.data.node_groups.new("PreviewCompositor", "CompositorNodeTree")
        tree.interface.new_socket("Image", in_out="OUTPUT", socket_type="NodeSocketColor")
        layers = tree.nodes.new("CompositorNodeRLayers")
        glare = tree.nodes.new("CompositorNodeGlare")
        output = tree.nodes.new("NodeGroupOutput")
        glare.inputs["Type"].default_value = "Bloom"
        glare.inputs["Threshold"].default_value = bloom["Threshold"]
        glare.inputs["Strength"].default_value = bloom["Intensity"]
        glare.inputs["Size"].default_value = 0.6
        tree.links.new(layers.outputs["Image"], glare.inputs["Image"])
        tree.links.new(glare.outputs["Image"], output.inputs[0])
        scene.compositing_node_group = tree
    except (AttributeError, KeyError, TypeError, ValueError, RuntimeError) as error:
        print(f"PREVIEW bloom skipped: {error}")


def main():
    repo = os.path.abspath(sys.argv[sys.argv.index("--") + 1] if "--" in sys.argv else ".")
    source = os.path.join(repo, "build", "lobby_hall.json")
    if not os.path.isfile(source):
        raise SystemExit(f"{source} not found; run `lune run tools/scene/build` first")
    with open(source, encoding="utf-8") as handle:
        hall = json.load(handle)
    with open(os.path.join(repo, "lobby.project.json"), encoding="utf-8") as handle:
        lighting = json.load(handle)["tree"]["Lighting"]
    export_dir = os.path.join(repo, "assets", "exports", "lobby")
    os.makedirs(export_dir, exist_ok=True)

    bpy.ops.wm.read_factory_settings(use_empty=True)
    scene = bpy.context.scene
    library = Library()
    collection = bpy.data.collections.new("LobbyHall")
    scene.collection.children.link(collection)
    parts = build_parts(collection, library, hall["parts"])
    build_lights(collection, hall["lights"])
    build_panels(collection, library, hall["panels"])
    build_texts(collection, library, hall["texts"])
    player = build_player(collection, library)
    setup_scene(scene, lighting)

    camera_data = bpy.data.cameras.new("PreviewCamera")
    camera_data.sensor_fit = "VERTICAL"
    camera = bpy.data.objects.new("PreviewCamera", camera_data)
    scene.collection.objects.link(camera)
    scene.camera = camera
    cutaway = [obj for obj in parts if obj.name.split(".")[0] in CUTAWAY]

    def frame(shot):
        position, target = to_blender(shot["camera"]), to_blender(shot["target"])
        camera.location = position
        camera.rotation_euler = (target - position).to_track_quat("-Z", "Y").to_euler()
        camera_data.angle_y = math.radians(shot["fov"])
        forward = (target.xy - position.xy).normalized()
        player.location = (position.xy + forward * 12 * S).to_3d()
        player.rotation_euler = (math.radians(90), 0, math.atan2(forward.x, -forward.y) + math.pi)
        player.scale = (S, S, S)
        for obj in player.children:
            obj.hide_render = not shot["player"]
        for obj in cutaway:
            obj.hide_render = shot.get("cutaway", False)
        scene.view_settings.exposure = shot["exposure"]

    only = [arg for arg in sys.argv if arg.startswith("--shot=")]
    for index, shot in enumerate(SHOTS):
        if only and only[0] != f"--shot={index}":
            continue
        frame(shot)
        scene.render.filepath = os.path.join(export_dir, shot["file"])
        bpy.ops.render.render(write_still=True)
        print(f"PREVIEW rendered {shot['file']}")

    frame(SHOTS[0])
    bpy.ops.wm.save_as_mainfile(filepath=os.path.join(repo, "build", "LOBBY_PREVIEW.blend"), compress=True)
    print(
        f"LOBBY PREVIEW OK: {len(parts)} parts, {len(hall['lights'])} lights, "
        f"{len(hall['panels'])} panels, {len(hall['texts'])} texts"
    )


if __name__ == "__main__":
    main()
