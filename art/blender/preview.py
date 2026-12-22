"""Renders a quick contact picture of a GLB for checking shapes (development only).

Usage: blender -b --factory-startup -P art/blender/preview.py -- model.glb out.png
"""

import math
import sys

import bpy
from mathutils import Vector

COLOURS = {
    "wall": (0.93, 0.89, 0.8), "roof_terracotta": (0.72, 0.33, 0.22), "roof_slate": (0.3, 0.34, 0.4),
    "stone": (0.7, 0.65, 0.58), "timber": (0.55, 0.37, 0.22), "glass": (0.2, 0.3, 0.4),
    "leaf": (0.8, 0.55, 0.2), "vine": (0.45, 0.55, 0.2), "grape": (0.35, 0.15, 0.3), "mound": (0.4, 0.55, 0.3),
    "cloth": (0.8, 0.5, 0.2), "door": (0.4, 0.25, 0.15), "sail": (0.9, 0.88, 0.8), "pine": (0.2, 0.35, 0.25),
    "bark": (0.35, 0.25, 0.18), "rock": (0.55, 0.53, 0.5), "roof": (0.5, 0.4, 0.3),
}


def colour(name):
    for key, value in COLOURS.items():
        if name.startswith(key):
            return value
    return (0.8, 0.2, 0.8)


def main():
    args = sys.argv[sys.argv.index("--") + 1:]
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.ops.import_scene.gltf(filepath=args[0])
    for mat in bpy.data.materials:
        mat.diffuse_color = (*colour(mat.name), 1.0)
    scene = bpy.context.scene
    scene.render.engine = "BLENDER_WORKBENCH"
    scene.display.shading.color_type = "MATERIAL"
    scene.display.shading.light = "STUDIO"
    scene.display.shading.show_shadows = True
    scene.display.shading.show_cavity = True
    scene.render.resolution_x = 1600
    scene.render.resolution_y = 1000
    low = Vector((1e9, 1e9, 1e9))
    high = Vector((-1e9, -1e9, -1e9))
    for obj in scene.objects:
        if obj.type == "MESH":
            for corner in obj.bound_box:
                world = obj.matrix_world @ Vector(corner)
                low = Vector(map(min, low, world))
                high = Vector(map(max, high, world))
    centre = (low + high) / 2
    span = max(high.x - low.x, high.y - low.y)
    cam_data = bpy.data.cameras.new("cam")
    cam_data.type = "ORTHO"
    cam_data.ortho_scale = span * 1.15
    cam = bpy.data.objects.new("cam", cam_data)
    scene.collection.objects.link(cam)
    cam.location = centre + Vector((0, -span, span * 0.8))
    cam.rotation_euler = (math.radians(52), 0, 0)
    scene.camera = cam
    scene.render.filepath = args[1]
    bpy.ops.render.render(write_still=True)


main()
