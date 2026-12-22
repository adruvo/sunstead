class_name Ghost
extends Node3D
## The building in hand at the cursor: the real model, see-through. Grey and hatched where
## it cannot stand.

const VALID_TRANSPARENCY: float = 0.2
const INVALID_TRANSPARENCY: float = 0.55

var _library: ModelLibrary
var _model: Node3D
var _model_key: String = ""
var _invalid_look: StandardMaterial3D
var _valid: bool = true


func setup(library: ModelLibrary) -> void:
	_library = library
	_invalid_look = StandardMaterial3D.new()
	_invalid_look.albedo_color = Color(0.55, 0.55, 0.58)
	_invalid_look.albedo_texture = _hatch()
	_invalid_look.uv1_triplanar = true
	_invalid_look.uv1_scale = Vector3.ONE * 3.0
	_invalid_look.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_invalid_look.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED


## Shows the building at a placement (null hides it).
func show_at(placed: Placement, valid: bool) -> void:
	if placed == null:
		visible = false
		return
	visible = true
	var key: String = "%s_%d" % [placed.kind.id, BuildingView.variant_for(placed.cell)]
	if key != _model_key or _model == null:
		if _model:
			_model.queue_free()
		_model = _library.make(key)
		add_child(_model)
		_model_key = key
		_valid = not valid
	_model.transform = BuildingView.model_transform(placed)
	if valid != _valid:
		_valid = valid
		_dress(_model)


func _dress(node: Node) -> void:
	if node is GeometryInstance3D:
		var geometry: GeometryInstance3D = node
		geometry.transparency = VALID_TRANSPARENCY if _valid else INVALID_TRANSPARENCY
		geometry.material_overlay = null if _valid else _invalid_look
		geometry.cast_shadow = (
			GeometryInstance3D.SHADOW_CASTING_SETTING_ON
			if _valid
			else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		)
	for child: Node in node.get_children():
		_dress(child)


static func _hatch() -> ImageTexture:
	var size: int = 32
	var image: Image = Image.create_empty(size, size, false, Image.FORMAT_RGBA8)
	for y: int in size:
		for x: int in size:
			var stripe: bool = posmod(x + y, 12) < 4
			image.set_pixel(x, y, Color(0.25, 0.25, 0.28, 0.8) if stripe else Color(1, 1, 1, 0.0))
	return ImageTexture.create_from_image(image)
