"""Shared modelling parts: bevelled solids, gables, lathes, named materials, GLB export.

Every script models in the game's own coordinates (Godot: x east, y up, z south, one unit
is one cell) through `g()`, so the numbers match the scored boxes in src/data/buildings.gd.
Materials carry a name only; the game gives each name its real material
(src/world/materials.gd).
"""

import math
import os
import sys

import bmesh
import bpy
from mathutils import Matrix, Vector


def g(x, y, z):
    """Game coordinates (x east, y up, z south) to Blender (x, y north, z up)."""
    return Vector((x, -z, y))


def begin():
    bpy.ops.wm.read_factory_settings(use_empty=True)


def out_path(name):
    folder = sys.argv[sys.argv.index("--") + 1]
    return os.path.join(os.path.abspath(folder), name + ".glb")


def material(name):
    found = bpy.data.materials.get(name)
    return found or bpy.data.materials.new(name)


class Part:
    """One mesh under construction. Every call names the material of what it adds."""

    def __init__(self, name):
        self.name = name
        self.mesh = bmesh.new()
        self.uv = self.mesh.loops.layers.uv.new("UVMap")
        self.materials = []

    def _slot(self, name):
        if name not in self.materials:
            self.materials.append(name)
        return self.materials.index(name)

    def take(self, piece, name, matrix, smooth=False):
        """Adds a bmesh piece, moved by matrix, with one material; frees the piece."""
        _unwrap(piece)
        piece.transform(matrix)
        slot = self._slot(name)
        source_uv = piece.loops.layers.uv.verify()
        copies = {v: self.mesh.verts.new(v.co) for v in piece.verts}
        for face in piece.faces:
            try:
                made = self.mesh.faces.new([copies[v] for v in face.verts])
            except ValueError:
                continue
            made.material_index = slot
            made.smooth = smooth
            for to_loop, from_loop in zip(made.loops, face.loops):
                to_loop[self.uv].uv = from_loop[source_uv].uv
        piece.free()

    def box(self, low, high, name, bevel=0.015, turn=0.0, tilt=0.0, pivot=None):
        """Box between two game-space corners, bevelled, optionally turned about y and
        tilted about x (degrees) around pivot (default: its centre)."""
        size = Vector((high[0] - low[0], high[2] - low[2], high[1] - low[1]))
        piece = bmesh.new()
        bmesh.ops.create_cube(piece, size=1.0)
        bmesh.ops.scale(piece, vec=size, verts=piece.verts)
        limit = min(size) * 0.45
        if bevel > 0:
            bmesh.ops.bevel(piece, geom=piece.edges[:], offset=min(bevel, limit), segments=2,
                            profile=0.6, affect="EDGES")
        centre = g((low[0] + high[0]) / 2, (low[1] + high[1]) / 2, (low[2] + high[2]) / 2)
        about = g(*pivot) if pivot else centre
        matrix = (
            Matrix.Translation(about)
            @ Matrix.Rotation(math.radians(-turn), 4, "Z")
            @ Matrix.Rotation(math.radians(tilt), 4, "X")
            @ Matrix.Translation(centre - about)
        )
        self.take(piece, name, matrix)

    def gable(self, x0, x1, z0, z1, eave, ridge, name, bevel=0.01):
        """Triangular prism: ridge along x at height ridge, eaves at z0 and z1."""
        piece = bmesh.new()
        mid = (z0 + z1) / 2
        outline = [g(x0, eave, z0), g(x0, eave, z1), g(x0, ridge, mid)]
        verts = [piece.verts.new(p) for p in outline]
        face = piece.faces.new(verts)
        result = bmesh.ops.extrude_face_region(piece, geom=[face])
        moved = [v for v in result["geom"] if isinstance(v, bmesh.types.BMVert)]
        bmesh.ops.translate(piece, vec=Vector((x1 - x0, 0, 0)), verts=moved)
        bmesh.ops.recalc_face_normals(piece, faces=piece.faces[:])
        if bevel > 0:
            bmesh.ops.bevel(piece, geom=piece.edges[:], offset=bevel, segments=1,
                            affect="EDGES")
        self.take(piece, name, Matrix.Identity(4))

    def lathe(self, profile, centre, name, sides=20, smooth=True, start=0.0):
        """Solid of revolution around a vertical axis at game (x, z) = centre.
        profile: list of (radius, height) from bottom to top. start turns the first corner
        (degrees), so a four-sided lathe can sit square to the cells."""
        piece = bmesh.new()
        rings = []
        for radius, height in profile:
            ring = []
            for i in range(sides):
                angle = 2 * math.pi * i / sides + math.radians(start)
                ring.append(piece.verts.new(g(centre[0] + radius * math.cos(angle), height,
                                              centre[1] + radius * math.sin(angle))))
            rings.append(ring)
        for lower, upper in zip(rings, rings[1:]):
            for i in range(sides):
                j = (i + 1) % sides
                piece.faces.new([lower[i], lower[j], upper[j], upper[i]])
        if profile[0][0] > 0:
            piece.faces.new(list(reversed(rings[0])))
        if profile[-1][0] > 0:
            piece.faces.new(rings[-1])
        bmesh.ops.recalc_face_normals(piece, faces=piece.faces[:])
        self.take(piece, name, Matrix.Identity(4), smooth=smooth)

    def tube(self, points, radii, name, sides=6):
        """A round tube through game-space points with a radius at each point (branches,
        twigs). The rings are carried along the path, so a bending tube does not twist."""
        piece = bmesh.new()
        path = [g(*p) for p in points]
        rings = []
        side = None
        for i, here in enumerate(path):
            ahead = path[min(i + 1, len(path) - 1)] - path[max(i - 1, 0)]
            ahead.normalize()
            if side is None:
                helper = Vector((0.0, 0.0, 1.0)) if abs(ahead.z) < 0.9 else Vector((1.0, 0.0, 0.0))
                side = ahead.cross(helper).normalized()
            else:
                side = (side - ahead * side.dot(ahead)).normalized()
            other = ahead.cross(side).normalized()
            ring_verts = []
            for k in range(sides):
                angle = 2 * math.pi * k / sides
                offset = (side * math.cos(angle) + other * math.sin(angle)) * radii[i]
                ring_verts.append(piece.verts.new(here + offset))
            rings.append(ring_verts)
        for lower, upper in zip(rings, rings[1:]):
            for k in range(sides):
                j = (k + 1) % sides
                piece.faces.new([lower[k], lower[j], upper[j], upper[k]])
        piece.faces.new(list(reversed(rings[0])))
        piece.faces.new(rings[-1])
        bmesh.ops.recalc_face_normals(piece, faces=piece.faces[:])
        self.take(piece, name, Matrix.Identity(4), smooth=True)

    def blob(self, centre, radius, name, squash=1.0, rings=7, sides=12, seed=0, rough=0.12):
        """Lumpy ball: a crown of leaves or a rock. radius per axis via squash on y."""
        piece = bmesh.new()
        bmesh.ops.create_uvsphere(piece, u_segments=sides, v_segments=rings, radius=1.0)
        for v in piece.verts:
            n = v.co.normalized()
            wobble = 1.0 + rough * math.sin(n.x * 5.1 + seed) * math.cos(n.y * 4.3 + seed * 1.7)
            wobble += rough * 0.6 * math.sin(n.z * 6.7 + seed * 2.3)
            v.co = Vector((n.x * radius[0] * wobble, n.y * radius[2] * wobble,
                           n.z * radius[1] * squash * wobble))
        self.take(piece, name, Matrix.Translation(g(*centre)), smooth=True)

    def done(self, parent=None, name=None):
        data = bpy.data.meshes.new(name or self.name)
        self.mesh.to_mesh(data)
        self.mesh.free()
        for slot_name in self.materials:
            data.materials.append(material(slot_name))
        obj = bpy.data.objects.new(name or self.name, data)
        bpy.context.scene.collection.objects.link(obj)
        if parent is not None:
            obj.parent = parent
        return obj


def ring(count, radius, centre=(0.0, 0.0), phase=0.0):
    """Points around a centre in game (x, z): (index, x, z, angle in degrees)."""
    for i in range(count):
        angle = phase + 2 * math.pi * i / count
        yield i, centre[0] + radius * math.cos(angle), centre[1] + radius * math.sin(angle), math.degrees(angle)


def empty(name, at=(0, 0, 0), parent=None):
    obj = bpy.data.objects.new(name, None)
    obj.location = g(*at)
    bpy.context.scene.collection.objects.link(obj)
    if parent is not None:
        obj.parent = parent
    return obj


def _unwrap(piece):
    """Metric box projection: one texture unit is one game unit."""
    uv = piece.loops.layers.uv.verify()
    bmesh.ops.recalc_face_normals(piece, faces=piece.faces[:])
    for face in piece.faces:
        n = face.normal
        axis = max(range(3), key=lambda i: abs(n[i]))
        for loop in face.loops:
            co = loop.vert.co
            if axis == 0:
                loop[uv].uv = (co.y, co.z)
            elif axis == 1:
                loop[uv].uv = (co.x, co.z)
            else:
                loop[uv].uv = (co.x, co.y)


def export(name):
    bpy.ops.export_scene.gltf(
        filepath=out_path(name), export_format="GLB", export_apply=True,
        export_materials="EXPORT", export_yup=True, export_texcoords=True,
        export_normals=True, export_animations=False,
    )
    print("wrote", out_path(name))
