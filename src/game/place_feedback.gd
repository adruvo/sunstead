class_name PlaceFeedback
extends RefCounted
## The sound of a placement: the material's thud, a pentatonic note that climbs with the
## points won, and a soft loss sound when the placement costs anything.

const PLACE_SOUNDS: Dictionary[StringName, StringName] = {
	&"timber": &"place_timber",
	&"stone": &"place_stone",
	&"earth": &"place_earth",
	&"cloth": &"place_cloth",
	&"leaves": &"place_leaves",
	&"hives": &"place_hives",
	&"glass": &"place_glass",
	&"ice": &"place_ice",
}


static func sound_for(material: StringName) -> StringName:
	return PLACE_SOUNDS.get(material, &"place_timber")


## True when the placement lost points somewhere (its own result or a neighbour's).
static func lost_anything(preview: PlacementPreview) -> bool:
	if preview.delta <= 0:
		return true
	return preview.changes.values().any(func(change: int) -> bool: return change < 0)


static func play(preview: PlacementPreview) -> void:
	Audio.play_sfx(sound_for(preview.placement.kind.material), 0.06)
	if preview.delta > 0:
		Audio.play_score(clampi(floori(preview.delta * 0.5), 0, 9))
	if lost_anything(preview):
		Audio.play_sfx(&"loss", 0.04)
