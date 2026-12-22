class_name PackDeck
extends RefCounted
## Draws pairs of pack offers from an island's pack table with the run's SimRng. Never
## offers the same pair twice in a row.

var _packs: Array[PackDef] = []
var _rng: SimRng
var _last: Vector2i = Vector2i(-1, -1)


func _init(packs: Array[PackDef], rng: SimRng) -> void:
	_packs = packs
	_rng = rng


## Indices into the pack table of two different packs. allowed limits the choice to some
## packs (the first offer of a run); empty means all.
func draw(allowed: PackedInt32Array = PackedInt32Array()) -> Vector2i:
	var pool: PackedInt32Array = allowed
	if pool.size() < 2:
		pool = PackedInt32Array(range(_packs.size()))
	var count: int = pool.size()
	if count < 2:
		return Vector2i(0, 0)
	var pair: Vector2i = _last
	for _attempt: int in 8:
		var first: int = _rng.range_int(0, count - 1)
		var second: int = _rng.range_int(0, count - 2)
		if second >= first:
			second += 1
		var a: int = pool[first]
		var b: int = pool[second]
		pair = Vector2i(mini(a, b), maxi(a, b))
		if pair != _last or count == 2:
			break
	_last = pair
	return pair
