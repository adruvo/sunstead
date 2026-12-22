class_name ValueNoise
extends RefCounted
## Smooth 2D value noise from integer hashing. No trigonometry, so it is the same on every
## platform.


static func hash01(x: int, z: int, seed_value: int) -> float:
	var h: int = x * 374761393 + z * 668265263 + seed_value * 1442695041
	h = (h ^ (h >> 13)) * 1274126177
	h = h ^ (h >> 16)
	return float(h & 0xFFFFFF) / 16777216.0


## Value in [0, 1) at a position, cells of the given size.
static func sample(x: float, z: float, cell_size: float, seed_value: int) -> float:
	var gx: float = x / cell_size
	var gz: float = z / cell_size
	var ix: int = floori(gx)
	var iz: int = floori(gz)
	var fx: float = _fade(gx - float(ix))
	var fz: float = _fade(gz - float(iz))
	var a: float = hash01(ix, iz, seed_value)
	var b: float = hash01(ix + 1, iz, seed_value)
	var c: float = hash01(ix, iz + 1, seed_value)
	var d: float = hash01(ix + 1, iz + 1, seed_value)
	var top: float = a + (b - a) * fx
	var bottom: float = c + (d - c) * fx
	return top + (bottom - top) * fz


## Two octaves, still in [0, 1).
static func fractal(x: float, z: float, cell_size: float, seed_value: int) -> float:
	var coarse: float = sample(x, z, cell_size, seed_value)
	var fine: float = sample(x, z, cell_size * 0.5, seed_value + 17)
	return coarse * 0.7 + fine * 0.3


static func _fade(t: float) -> float:
	return t * t * (3.0 - 2.0 * t)
