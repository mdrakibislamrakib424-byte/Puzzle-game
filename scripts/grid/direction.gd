extends RefCounted
## Eight-way direction helpers. Index 0 = up, then clockwise in 45 degree steps.

enum Dir { N, NE, E, SE, S, SW, W, NW }

const COUNT: int = 8
const VECTORS: Array[Vector2i] = [
	Vector2i(0, -1), Vector2i(1, -1), Vector2i(1, 0), Vector2i(1, 1),
	Vector2i(0, 1), Vector2i(-1, 1), Vector2i(-1, 0), Vector2i(-1, -1),
]


static func is_valid(dir: int) -> bool:
	return dir >= 0 and dir < COUNT


## Grid step for a direction (wraps around for out-of-range input).
static func to_vector(dir: int) -> Vector2i:
	return VECTORS[posmod(dir, COUNT)]


## Rotation in radians of an "up" arrow glyph for this direction.
static func to_angle(dir: int) -> float:
	return deg_to_rad(45.0 * float(posmod(dir, COUNT)))
