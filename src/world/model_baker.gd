class_name ModelBaker
extends RefCounted
## Folds the surfaces of an imported model mesh into one surface for the shared model
## shader: each named material becomes vertex colour (linear albedo, roughness in alpha)
## and UV2 (detail layer, flags). One draw call per mesh instead of one per material; a
## model with clear glass (glasshouse panes, a lighthouse lantern) gets a second, see-
## through surface. The models are baked once when they are built (tools/bake_models.gd)
## and stored in assets/models/baked, so the game never bakes them while loading.

## Surface names of a baked mesh: they say which material a stored model gets at load.
const SOLID_SURFACE: String = "solid"
const CLEAR_SURFACE: String = "clear"
## Level of detail generation for the stored models (degrees, as the scene importer).
const LOD_MERGE_ANGLE: float = 60.0
const LOD_SPLIT_ANGLE: float = 25.0


## Bakes every mesh under node in place for storing (tools/bake_models.gd): one solid and
## one clear surface, levels of detail, no materials (they are made by code and set by
## dress() when the models load).
static func bake_tree_stored(node: Node) -> void:
	if node is MeshInstance3D:
		var instance: MeshInstance3D = node
		instance.mesh = _assemble(instance.mesh, true)
	for child: Node in node.get_children():
		bake_tree_stored(child)


## A baked mesh with its materials from surfaces given as [mesh arrays, material name],
## for meshes made while playing (plinths). Reads nothing back from a mesh.
static func bake_arrays(parts: Array[Array]) -> ArrayMesh:
	var solid: SurfaceGather = SurfaceGather.new()
	var clear: SurfaceGather = SurfaceGather.new()
	for part: Array in parts:
		var arrays: Array = part[0]
		var surface_name: StringName = part[1]
		var target: SurfaceGather = clear if Materials.is_clear(surface_name) else solid
		target.add(arrays, Materials.vertex_look(surface_name))
	var mesh: ArrayMesh = _build(solid, clear, false)
	dress(mesh)
	return mesh


## Gives every surface of a baked mesh its material by the surface name.
static func dress(mesh: ArrayMesh) -> void:
	for surface: int in mesh.get_surface_count():
		var clear: bool = mesh.surface_get_name(surface) == CLEAR_SURFACE
		var look: Material = Materials.glass_material() if clear else Materials.model_material()
		mesh.surface_set_material(surface, look)


static func _assemble(source: Mesh, with_lods: bool) -> ArrayMesh:
	var solid: SurfaceGather = SurfaceGather.new()
	var clear: SurfaceGather = SurfaceGather.new()
	for surface: int in source.get_surface_count():
		var imported: Material = source.surface_get_material(surface)
		var surface_name: StringName = StringName(imported.resource_name) if imported else &""
		var target: SurfaceGather = clear if Materials.is_clear(surface_name) else solid
		target.add(source.surface_get_arrays(surface), Materials.vertex_look(surface_name))
	var mesh: ArrayMesh = _build(solid, clear, with_lods)
	mesh.resource_name = source.resource_name
	return mesh


## One solid and (when there is glass) one clear surface, named for dress().
static func _build(solid: SurfaceGather, clear: SurfaceGather, with_lods: bool) -> ArrayMesh:
	var importer: ImporterMesh = ImporterMesh.new()
	for part: SurfaceGather in [solid, clear]:
		if part.is_empty():
			continue
		var part_name: String = CLEAR_SURFACE if part == clear else SOLID_SURFACE
		importer.add_surface(Mesh.PRIMITIVE_TRIANGLES, part.arrays(), [], {}, null, part_name)
	if with_lods:
		importer.generate_lods(LOD_MERGE_ANGLE, LOD_SPLIT_ANGLE, [])
	return importer.get_mesh()


## The vertices of the surfaces that go into one baked surface.
class SurfaceGather:
	var vertices: PackedVector3Array = PackedVector3Array()
	var normals: PackedVector3Array = PackedVector3Array()
	var tangents: PackedFloat32Array = PackedFloat32Array()
	var uvs: PackedVector2Array = PackedVector2Array()
	var looks: PackedVector2Array = PackedVector2Array()
	var colours: PackedColorArray = PackedColorArray()
	var indices: PackedInt32Array = PackedInt32Array()

	func is_empty() -> bool:
		return vertices.is_empty()

	## Appends one source surface with its look (from Materials.vertex_look).
	func add(arrays: Array, look: Array) -> void:
		var offset: int = vertices.size()
		var surface_vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		var count: int = surface_vertices.size()
		vertices.append_array(surface_vertices)
		var surface_normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
		normals.append_array(surface_normals)
		uvs.append_array(ModelBaker._or_zero_uvs(arrays[Mesh.ARRAY_TEX_UV], count))
		tangents.append_array(ModelBaker._or_flat_tangents(arrays[Mesh.ARRAY_TANGENT], count))
		var colour_part: PackedColorArray = PackedColorArray()
		colour_part.resize(count)
		var tint: Color = look[0]
		colour_part.fill(tint)
		colours.append_array(colour_part)
		var look_part: PackedVector2Array = PackedVector2Array()
		look_part.resize(count)
		var layer: Vector2 = look[1]
		look_part.fill(layer)
		looks.append_array(look_part)
		var surface_indices: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
		if surface_indices.is_empty():
			for index: int in count:
				indices.append(offset + index)
		else:
			for index: int in surface_indices:
				indices.append(offset + index)

	func arrays() -> Array:
		var baked: Array = []
		baked.resize(Mesh.ARRAY_MAX)
		baked[Mesh.ARRAY_VERTEX] = vertices
		baked[Mesh.ARRAY_NORMAL] = normals
		baked[Mesh.ARRAY_TANGENT] = tangents
		baked[Mesh.ARRAY_TEX_UV] = uvs
		baked[Mesh.ARRAY_TEX_UV2] = looks
		baked[Mesh.ARRAY_COLOR] = colours
		baked[Mesh.ARRAY_INDEX] = indices
		return baked


static func _or_zero_uvs(value: Variant, count: int) -> PackedVector2Array:
	if value is PackedVector2Array:
		var uvs: PackedVector2Array = value
		if uvs.size() == count:
			return uvs
	push_error("A model surface has no UVs; the detail map will be flat on it")
	var zero: PackedVector2Array = PackedVector2Array()
	zero.resize(count)
	return zero


static func _or_flat_tangents(value: Variant, count: int) -> PackedFloat32Array:
	if value is PackedFloat32Array:
		var tangents: PackedFloat32Array = value
		if tangents.size() == count * 4:
			return tangents
	push_error("A model surface has no tangents; its normal map will look flat")
	var flat: PackedFloat32Array = PackedFloat32Array()
	for index: int in count:
		flat.append_array([1.0, 0.0, 0.0, 1.0])
	return flat
