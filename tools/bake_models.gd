extends SceneTree
## Bakes the model files in assets/models into assets/models/baked (ModelBaker): one
## surface per model for the shared shader, levels of detail, stamped with the sources
## (ModelLibrary.source_stamp). The game loads only the baked files. Run after the Blender
## scripts or a change to Materials or ModelBaker: tools\bake_models.cmd (build_models.cmd
## runs it). A test fails when a baked file is older than its sources.


func _init() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(ModelLibrary.BAKED_FOLDER))
	var failed: int = 0
	for path: String in ModelLibrary.PATHS:
		if not _bake_file(path):
			failed += 1
	print("Baked %d model files, %d failed" % [ModelLibrary.PATHS.size() - failed, failed])
	quit(1 if failed > 0 else 0)


func _bake_file(path: String) -> bool:
	var scene: PackedScene = load(path)
	if scene == null:
		printerr("Cannot load models from %s" % path)
		return false
	var source: Node = scene.instantiate()
	var root: Node3D = Node3D.new()
	root.name = path.get_file().get_basename()
	for child: Node in source.get_children():
		if child is Node3D:
			var model: Node3D = child
			source.remove_child(model)
			model.owner = null
			_own(model, null)
			model.transform = Transform3D.IDENTITY
			ModelBaker.bake_tree_stored(model)
			root.add_child(model)
	source.free()
	_own(root, root)
	root.set_meta(ModelLibrary.STAMP_META, ModelLibrary.source_stamp(path))
	var packed: PackedScene = PackedScene.new()
	var error: Error = packed.pack(root)
	var models: int = root.get_child_count()
	root.free()
	if error != OK:
		printerr("Cannot pack the baked models of %s: %s" % [path, error_string(error)])
		return false
	var target: String = ModelLibrary.baked_path(path)
	error = ResourceSaver.save(packed, target, ResourceSaver.FLAG_COMPRESS)
	if error != OK:
		printerr("Cannot save %s: %s" % [target, error_string(error)])
		return false
	print("%s: %d models" % [target, models])
	return true


## Makes every node under a node owned by owner_node (the baked root, so packing keeps
## them; null first, so the imported scene no longer owns them).
func _own(node: Node, owner_node: Node) -> void:
	for child: Node in node.get_children():
		child.owner = owner_node
		_own(child, owner_node)
