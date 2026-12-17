extends Control
## Three vector stars (earned = gold, not earned = dim).

const Palette = preload("res://scripts/ui/palette.gd")

const STAR_SIZE: float = 120.0
const STAR_GAP: float = 22.0

var _stars: int = 0


func set_stars(count: int) -> void:
	_stars = clampi(count, 0, 3)
	custom_minimum_size = Vector2(3.0 * STAR_SIZE + 2.0 * STAR_GAP, STAR_SIZE)
	queue_redraw()


func _draw() -> void:
	for i: int in 3:
		var center: Vector2 = Vector2(float(i) * (STAR_SIZE + STAR_GAP) + STAR_SIZE * 0.5, STAR_SIZE * 0.52)
		var earned: bool = i < _stars
		var shadow: PackedVector2Array = _star_points(center + Vector2(0.0, 6.0), STAR_SIZE * 0.5)
		var face: PackedVector2Array = _star_points(center, STAR_SIZE * 0.5)
		if earned:
			draw_colored_polygon(shadow, Palette.ACCENT.darkened(0.45))
			draw_colored_polygon(face, Palette.ACCENT)
		else:
			draw_colored_polygon(face, Color(1.0, 1.0, 1.0, 0.12))


static func _star_points(center: Vector2, outer_radius: float) -> PackedVector2Array:
	var points: PackedVector2Array = PackedVector2Array()
	for k: int in 10:
		var radius: float = outer_radius if k % 2 == 0 else outer_radius * 0.46
		var angle: float = -PI / 2.0 + float(k) * PI / 5.0
		points.append(center + Vector2(cos(angle), sin(angle)) * radius)
	return points
