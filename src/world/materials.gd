class_name Materials
extends RefCounted
## Every surface material of the models, by the name the Blender scripts give it
## (art/blender/*.py). Colours follow docs/art-bible.md; the grey detail maps from
## art/textures add plaster, grain and courses without changing the colour.

enum Detail { NONE, PLASTER, WOOD, STONE, ROOF, LEAVES, CLOTH }

## name: [albedo, detail, roughness]
const TABLE: Dictionary[StringName, Array] = {
	&"wall_lime": [Color("f3e9d6"), Detail.PLASTER, 0.92],
	&"wall_ochre": [Color("e6c58f"), Detail.PLASTER, 0.92],
	&"wall_white": [Color("f7f1e6"), Detail.PLASTER, 0.9],
	&"stone": [Color("b3a796"), Detail.STONE, 0.95],
	&"stone_warm": [Color("c2a98a"), Detail.STONE, 0.95],
	&"stone_dark": [Color("857a6c"), Detail.STONE, 0.95],
	&"timber": [Color("8a5a36"), Detail.WOOD, 0.85],
	&"timber_dark": [Color("5e3d28"), Detail.WOOD, 0.85],
	&"planks_dark": [Color("6a4a33"), Detail.WOOD, 0.88],
	&"door": [Color("7a4a2c"), Detail.WOOD, 0.8],
	&"door_dark": [Color("4a3226"), Detail.WOOD, 0.85],
	&"basket": [Color("b48a52"), Detail.WOOD, 0.9],
	&"roof_terracotta": [Color("b9573a"), Detail.ROOF, 0.8],
	&"roof_terracotta_dark": [Color("9c4630"), Detail.ROOF, 0.8],
	&"roof_slate": [Color("4e5866"), Detail.ROOF, 0.7],
	&"roof_moss": [Color("6f7d45"), Detail.LEAVES, 0.95],
	&"roof_thatch": [Color("b99a5a"), Detail.WOOD, 0.95],
	&"glass": [Color("2c3e55"), Detail.NONE, 0.25],
	&"glass_dark": [Color("1f2733"), Detail.NONE, 0.4],
	&"glass_stained": [Color("4a5f8c"), Detail.NONE, 0.3],
	&"brass": [Color("c9a14a"), Detail.NONE, 0.4],
	&"gold": [Color("e7bb4c"), Detail.NONE, 0.35],
	&"iron": [Color("3a3a3e"), Detail.NONE, 0.6],
	&"paint_blue": [Color("41557f"), Detail.WOOD, 0.75],
	&"paint_green": [Color("4f6b45"), Detail.WOOD, 0.75],
	&"paint_red": [Color("9c3b2e"), Detail.WOOD, 0.75],
	&"cloth_ochre": [Color("d99a3c"), Detail.CLOTH, 0.95],
	&"cloth_red": [Color("b8432f"), Detail.CLOTH, 0.95],
	&"sail": [Color("eadfc8"), Detail.CLOTH, 0.95],
	&"herbs": [Color("7b8f3a"), Detail.LEAVES, 0.95],
	&"peppers": [Color("c2402c"), Detail.LEAVES, 0.6],
	&"soil": [Color("8a6a48"), Detail.PLASTER, 1.0],
	&"mound": [Color("6f8b47"), Detail.LEAVES, 0.95],
	&"moss": [Color("5f7a3c"), Detail.LEAVES, 1.0],
	&"grass_tuft": [Color("7d8f45"), Detail.LEAVES, 0.95],
	&"grass_blade": [Color("8d9a4c"), Detail.NONE, 0.9],
	&"vine_leaf": [Color("7b8f3a"), Detail.LEAVES, 0.85],
	&"grape_dark": [Color("5a2e4e"), Detail.NONE, 0.45],
	&"grape_gold": [Color("c9b24a"), Detail.NONE, 0.45],
	&"leaf_green": [Color("6f8b47"), Detail.LEAVES, 0.85],
	&"leaf_orchard": [Color("8a9a3e"), Detail.LEAVES, 0.85],
	&"leaf_orchard_gold": [Color("c8a23e"), Detail.LEAVES, 0.85],
	&"leaf_autumn_gold": [Color("d39a32"), Detail.LEAVES, 0.85],
	&"leaf_autumn_red": [Color("a94a2a"), Detail.LEAVES, 0.85],
	&"leaf_autumn_orange": [Color("c8742e"), Detail.LEAVES, 0.85],
	&"pine_needles": [Color("3f5634"), Detail.LEAVES, 0.9],
	&"bark": [Color("5a4232"), Detail.WOOD, 0.95],
	&"rock": [Color("a39a8c"), Detail.STONE, 0.95],
	&"fruit_red": [Color("c23b2c"), Detail.NONE, 0.4],
	&"fruit_gold": [Color("e2b13c"), Detail.NONE, 0.4],
	&"flower_red": [Color("d0503a"), Detail.NONE, 0.7],
	&"flower_white": [Color("f4efe2"), Detail.NONE, 0.7],
	&"flower_violet": [Color("8a6aa8"), Detail.NONE, 0.7],
	&"mushroom_cap": [Color("b5532f"), Detail.NONE, 0.6],
	&"mushroom_stem": [Color("efe3c8"), Detail.NONE, 0.8],
}
const DETAIL_FILES: Dictionary[Detail, String] = {
	Detail.PLASTER: "plaster",
	Detail.WOOD: "wood",
	Detail.STONE: "stone",
	Detail.ROOF: "roof",
	Detail.LEAVES: "leaves",
	Detail.CLOTH: "cloth",
}
const TEXTURE_FOLDER: String = "res://assets/textures/"
const GLOWING: Array[StringName] = [&"glass", &"glass_stained"]
const WINDOW_GLOW: Color = Color("ffb35c")
const FOLIAGE: Array[Detail] = [Detail.LEAVES]

var _cache: Dictionary[StringName, StandardMaterial3D] = {}


## The material for a model surface name. Unknown names are an error and get a loud
## magenta so they cannot slip through review.
func get_material(surface_name: StringName) -> StandardMaterial3D:
	if _cache.has(surface_name):
		return _cache[surface_name]
	var made: StandardMaterial3D = _make(surface_name)
	_cache[surface_name] = made
	return made


static func has_material(surface_name: StringName) -> bool:
	return TABLE.has(surface_name)


## Lamps behind the windows: 0 by day, 1 at dusk.
func set_window_glow(amount: float) -> void:
	for surface_name: StringName in GLOWING:
		var glass: StandardMaterial3D = get_material(surface_name)
		glass.emission_energy_multiplier = 2.2 * clampf(amount, 0.0, 1.0)


## Gives every mesh surface under node the material named like its imported material.
func dress(node: Node) -> void:
	if node is MeshInstance3D:
		var instance: MeshInstance3D = node
		var mesh: Mesh = instance.mesh
		for surface: int in mesh.get_surface_count():
			var imported: Material = mesh.surface_get_material(surface)
			var surface_name: StringName = StringName(imported.resource_name) if imported else &""
			instance.set_surface_override_material(surface, get_material(surface_name))
	for child: Node in node.get_children():
		dress(child)


func _make(surface_name: StringName) -> StandardMaterial3D:
	var material: StandardMaterial3D = StandardMaterial3D.new()
	material.resource_name = String(surface_name)
	if not TABLE.has(surface_name):
		push_error("No material named '%s'" % surface_name)
		material.albedo_color = Color.MAGENTA
		return material
	var row: Array = TABLE[surface_name]
	var albedo: Color = row[0]
	var detail: Detail = row[1]
	var roughness: float = row[2]
	material.albedo_color = albedo
	material.roughness = roughness
	if DETAIL_FILES.has(detail):
		var file: String = DETAIL_FILES[detail]
		material.albedo_texture = load(TEXTURE_FOLDER + file + "_detail.png")
		material.normal_enabled = true
		material.normal_texture = load(TEXTURE_FOLDER + file + "_normal.png")
		material.normal_scale = 0.6
		material.uv1_scale = Vector3.ONE * 1.5
	if detail in FOLIAGE:
		material.rim_enabled = true
		material.rim = 0.35
		material.rim_tint = 0.6
		material.backlight_enabled = true
		material.backlight = Color(albedo.lightened(0.2), 1.0) * 0.35
	if surface_name in GLOWING:
		material.emission_enabled = true
		material.emission = WINDOW_GLOW
		material.emission_energy_multiplier = 0.0
		material.metallic_specular = 0.8
	return material
