class_name InstancedSet
extends Node3D
## Many copies of a few models drawn with one MultiMesh per model: trees, rocks, props.
## Add transforms per model name, then call commit(). One draw call per model.

var shadows: bool = true
var _library: ModelLibrary
var _transforms: Dictionary[String, Array] = {}
var _holders: Dictionary[String, MultiMeshInstance3D] = {}


func setup(library: ModelLibrary, cast_shadows: bool) -> void:
	_library = library
	shadows = cast_shadows


func clear() -> void:
	for model_name: String in _transforms:
		_transforms[model_name].clear()


func add(model_name: String, placed: Transform3D) -> void:
	if not _transforms.has(model_name):
		_transforms[model_name] = []
	_transforms[model_name].append(placed)


func count() -> int:
	var total: int = 0
	for list: Array in _transforms.values():
		total += list.size()
	return total


## Pushes the transforms into the MultiMeshes (creating them on first use).
func commit() -> void:
	for model_name: String in _transforms:
		var list: Array = _transforms[model_name]
		var holder: MultiMeshInstance3D = _holders.get(model_name, null)
		if holder == null:
			if list.is_empty():
				continue
			holder = _make(model_name)
		var multi: MultiMesh = holder.multimesh
		multi.instance_count = list.size()
		for index: int in list.size():
			var placed: Transform3D = list[index]
			multi.set_instance_transform(index, placed)
		holder.visible = not list.is_empty()


func _make(model_name: String) -> MultiMeshInstance3D:
	var multi: MultiMesh = MultiMesh.new()
	multi.transform_format = MultiMesh.TRANSFORM_3D
	multi.mesh = _library.mesh_of(model_name)
	var holder: MultiMeshInstance3D = MultiMeshInstance3D.new()
	holder.name = model_name.to_pascal_case()
	holder.multimesh = multi
	holder.cast_shadow = (
		GeometryInstance3D.SHADOW_CASTING_SETTING_ON
		if shadows
		else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	)
	add_child(holder)
	_holders[model_name] = holder
	return holder
