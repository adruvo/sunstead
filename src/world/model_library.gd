class_name ModelLibrary
extends RefCounted
## The building and nature models, baked for the shared model shader (ModelBaker). The
## Blender scripts write assets/models/*.glb with models named <id>_<variant> (see
## art/blender/buildings.py); tools/bake_models.gd bakes them once into
## assets/models/baked/*.scn, stamped with the sources they came from, so loading only
## reads finished meshes. Each library (the menu island, every island) instantiates its own
## copies; the meshes are shared and get their code-made materials when they load.

const BUILDINGS_PATH: String = "res://assets/models/buildings.glb"
const NATURE_PATH: String = "res://assets/models/nature.glb"
const PROPS_PATH: String = "res://assets/models/props.glb"
const LANDMARKS_PATH: String = "res://assets/models/landmarks.glb"
const SUMMER_BUILDINGS_PATH: String = "res://assets/models/summer_buildings.glb"
const SUMMER_AUTUMN_LANDMARKS_PATH: String = "res://assets/models/summer_autumn_landmarks.glb"
const WINTER_BUILDINGS_PATH: String = "res://assets/models/winter_buildings.glb"
const WINTER_LANDMARKS_PATH: String = "res://assets/models/winter_landmarks.glb"
## Every model file, in the order they are loaded.
const PATHS: Array[String] = [
	BUILDINGS_PATH,
	NATURE_PATH,
	PROPS_PATH,
	LANDMARKS_PATH,
	SUMMER_BUILDINGS_PATH,
	SUMMER_AUTUMN_LANDMARKS_PATH,
	WINTER_BUILDINGS_PATH,
	WINTER_LANDMARKS_PATH,
]
const BAKED_FOLDER: String = "res://assets/models/baked/"
## The scripts whose code shapes a baked model: a change to them needs a new bake.
const BAKE_SCRIPTS: Array[String] = [
	"res://src/world/materials.gd",
	"res://src/world/model_baker.gd",
]
## Meta on the root of a baked file: the stamp of the sources it was baked from.
const STAMP_META: StringName = &"source_stamp"
const VARIANTS: int = 3
const FEATURE_MODELS: Dictionary[IslandFeature.Kind, String] = {
	IslandFeature.Kind.ROUND_TREE: "round_tree",
	IslandFeature.Kind.PINE: "pine",
	IslandFeature.Kind.ROCK: "rock",
	IslandFeature.Kind.LANDMARK: "landmark",
}

static var _scenes: Dictionary[String, PackedScene] = {}

var _sources: Dictionary[String, Node3D] = {}


func _init() -> void:
	for path: String in PATHS:
		var scene: PackedScene = _baked_scene(path)
		if scene == null:
			continue
		var root: Node = scene.instantiate()
		for child: Node in root.get_children():
			if child is Node3D:
				var model: Node3D = child
				root.remove_child(model)
				_dress(model)
				_sources[String(model.name)] = model
		root.free()


## Where the baked models of a model file are stored.
static func baked_path(source: String) -> String:
	return BAKED_FOLDER + source.get_file().get_basename() + ".scn"


## The stamp of a model file and the bake scripts; a baked file must carry the same.
## Scripts are read without carriage returns, so a checkout's line endings do not matter.
static func source_stamp(source: String) -> String:
	var parts: PackedStringArray = PackedStringArray([FileAccess.get_md5(source)])
	for script: String in BAKE_SCRIPTS:
		parts.append(FileAccess.get_file_as_string(script).replace("\r", "").md5_text())
	return "-".join(parts)


static func _baked_scene(source: String) -> PackedScene:
	if _scenes.has(source):
		return _scenes[source]
	var path: String = baked_path(source)
	var scene: PackedScene = load(path) if ResourceLoader.exists(path) else null
	if scene == null:
		push_error("Cannot load the baked models %s (run tools\\bake_models.cmd)" % path)
		return null
	_scenes[source] = scene
	return scene


static func _dress(node: Node) -> void:
	if node is MeshInstance3D:
		var instance: MeshInstance3D = node
		var mesh: ArrayMesh = instance.mesh as ArrayMesh
		if mesh:
			ModelBaker.dress(mesh)
	for child: Node in node.get_children():
		_dress(child)


## Frees the source models. Call when the library is no longer needed.
func release() -> void:
	for model: Node3D in _sources.values():
		model.free()
	_sources.clear()


func has_model(model_name: String) -> bool:
	return _sources.has(model_name)


## A new copy of a model, or an empty node (and an error) when it is missing.
func make(model_name: String) -> Node3D:
	if not _sources.has(model_name):
		push_error("No model named %s" % model_name)
		return Node3D.new()
	var copy: Node3D = _sources[model_name].duplicate()
	return copy


func building(id: StringName, variant: int) -> Node3D:
	return make("%s_%d" % [id, posmod(variant, VARIANTS)])


static func feature_name(kind: IslandFeature.Kind, variant: int) -> String:
	return "%s_%d" % [FEATURE_MODELS[kind], posmod(variant, VARIANTS)]


## The first mesh found in a model, for MultiMesh drawing (trees, tufts, flowers). Baked
## meshes carry the model material on their surface.
func mesh_of(model_name: String) -> Mesh:
	if not _sources.has(model_name):
		push_error("No model named %s" % model_name)
		return null
	var instance: MeshInstance3D = _first_mesh(_sources[model_name])
	if instance == null:
		push_error("Model %s has no mesh" % model_name)
		return null
	return instance.mesh


## Bounds of a model in its own frame without its moving parts (the windmill's sails).
## The content test holds them against the scored boxes.
func bounds_of(model_name: String) -> AABB:
	if not _sources.has(model_name):
		return AABB()
	return _bounds(_sources[model_name], Transform3D.IDENTITY)


func _bounds(node: Node3D, parent: Transform3D) -> AABB:
	var here: Transform3D = parent * node.transform
	var result: AABB = AABB()
	var started: bool = false
	if node is MeshInstance3D:
		var instance: MeshInstance3D = node
		result = here * instance.mesh.get_aabb()
		started = true
	for child: Node in node.get_children():
		if child is Node3D and not String(child.name).ends_with("_sails"):
			var child_3d: Node3D = child
			var part: AABB = _bounds(child_3d, here)
			if part.size == Vector3.ZERO:
				continue
			result = result.merge(part) if started else part
			started = true
	return result


static func _first_mesh(node: Node) -> MeshInstance3D:
	if node is MeshInstance3D:
		return node
	for child: Node in node.get_children():
		var found: MeshInstance3D = _first_mesh(child)
		if found:
			return found
	return null
