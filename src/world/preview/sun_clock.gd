class_name SunClock
extends Node3D
## Sixteen marks around the building in hand, one per sun sample, set where the sun stands
## at that time. Bright gold: the building gets sun then; blue: shade; faded: outside the
## hours it cares about. Landmarks show the ring of their reach instead.

const MARK_RADIUS: float = 0.14
const LIFT: float = 0.06

var _marks: MultiMeshInstance3D
var _reach: MeshInstance3D


func _ready() -> void:
	var disc: CylinderMesh = CylinderMesh.new()
	disc.top_radius = MARK_RADIUS
	disc.bottom_radius = MARK_RADIUS
	disc.height = 0.035
	disc.radial_segments = 20
	var look: StandardMaterial3D = StandardMaterial3D.new()
	look.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	look.vertex_color_use_as_albedo = true
	look.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	look.no_depth_test = true
	look.render_priority = 2
	disc.material = look
	var multi: MultiMesh = MultiMesh.new()
	multi.transform_format = MultiMesh.TRANSFORM_3D
	multi.use_colors = true
	multi.mesh = disc
	multi.instance_count = SunPath.SAMPLES
	_marks = MultiMeshInstance3D.new()
	_marks.multimesh = multi
	_marks.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_marks)
	var torus: TorusMesh = TorusMesh.new()
	torus.rings = 64
	torus.ring_segments = 6
	var ring_look: StandardMaterial3D = look.duplicate()
	ring_look.vertex_color_use_as_albedo = false
	ring_look.albedo_color = Color(Palette.ACCENT, 0.55)
	torus.material = ring_look
	_reach = MeshInstance3D.new()
	_reach.mesh = torus
	_reach.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_reach)
	visible = false


func show_for(preview: PlacementPreview, path: SunPath) -> void:
	if preview == null or preview.placement == null:
		visible = false
		return
	visible = true
	var placed: Placement = preview.placement
	var kind: BuildingKind = placed.kind
	var centre: Vector2 = placed.centre()
	var size: Vector2 = Vector2(kind.turned_size(placed.rotation))
	var light_rule: bool = (
		kind.rule == BuildingKind.Rule.SUN or kind.rule == BuildingKind.Rule.SHADE
	)
	_marks.visible = light_rule
	_reach.visible = kind.rule == BuildingKind.Rule.NEIGHBOURS
	if _reach.visible:
		var torus: TorusMesh = _reach.mesh
		torus.inner_radius = kind.radius - 0.05
		torus.outer_radius = kind.radius + 0.05
		_reach.position = Vector3(centre.x, placed.base + LIFT, centre.y)
	if not light_rule:
		return
	var radius: float = size.length() * 0.5 + 0.45
	var window: int = SunPath.window_mask(kind.window)
	for index: int in SunPath.SAMPLES:
		var toward_sun: Vector3 = path.sample(index)
		var flat: Vector2 = Vector2(toward_sun.x, toward_sun.z).normalized() * radius
		var at: Vector3 = Vector3(centre.x + flat.x, placed.base + LIFT, centre.y + flat.y)
		_marks.multimesh.set_instance_transform(index, Transform3D(Basis.IDENTITY, at))
		var lit: float = lit_share(preview.masks, index)
		var colour: Color = Palette.SHADE.lerp(Palette.ACCENT, lit)
		if (window >> index) & 1 == 0:
			colour = Color(colour.lerp(Color(0.8, 0.8, 0.8), 0.6), 0.35)
		_marks.multimesh.set_instance_color(index, colour)


## Share of the probes lit at one sample.
static func lit_share(masks: PackedInt32Array, index: int) -> float:
	if masks.is_empty():
		return 0.0
	var lit: int = 0
	for mask: int in masks:
		lit += (mask >> index) & 1
	return float(lit) / float(masks.size())
