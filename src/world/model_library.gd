class_name ModelLibrary
extends RefCounted
## The building and nature models from assets/models, baked for the shared model shader
## (ModelBaker). Models are named <id>_<variant> in the files (see art/blender/buildings.py).
## Baking every model takes seconds, so it happens once per process: the baked models are
## kept as packed scenes, and each library (the menu island, every island) instantiates its
## own copies from them.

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
const VARIANTS: int = 3
const FEATURE_MODELS: Dictionary[IslandFeature.Kind, String] = {
	IslandFeature.Kind.ROUND_TREE: "round_tree",
	IslandFeature.Kind.PINE: "pine",
	IslandFeature.Kind.ROCK: "rock",
	IslandFeature.Kind.LANDMARK: "landmark",
}

static var _baked: Dictionary[String, PackedScene] = {}

var _sources: Dictionary[String, Node3D] = {}


func _init() -> void:
	if _baked.is_empty():
		_bake_all()
	for model_name: String in _baked:
		var model: Node3D = _baked[model_name].instantiate()
		_sources[model_name] = model


static func _bake_all() -> void:
	for path: String in PATHS:
		var scene: PackedScene = load(path)
		if scene == null:
			push_error("Cannot load models from %s" % path)
			continue
		var root: Node = scene.instantiate()
		for child: Node in root.get_children():
			if child is Node3D:
				var model: Node3D = child
				root.remove_child(model)
				model.transform = Transform3D.IDENTITY
				ModelBaker.bake_tree(model)
				_own(model, model)
				var packed: PackedScene = PackedScene.new()
				var error: Error = packed.pack(model)
				if error != OK:
					push_error("Cannot keep the baked model %s (error %d)" % [model.name, error])
				else:
					_baked[String(model.name)] = packed
				model.free()
		root.free()


## Makes every node under a model part of it, so packing keeps them.
static func _own(node: Node, owner_node: Node) -> void:
	for child: Node in node.get_children():
		child.owner = owner_node
		_own(child, owner_node)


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
