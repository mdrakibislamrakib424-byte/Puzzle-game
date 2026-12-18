extends RefCounted
## Plain data container for one level (parsed from JSON).

var id: int = 0
var world: int = 1
var level_name: String = ""
var difficulty: String = "beginner"
var width: int = 0
var height: int = 0
var lives: int = 3
var par_moves: int = 0
var ordered_colors: bool = false
## Simple view of every arrow: Vector3i(x, y, direction).
var arrows: Array[Vector3i] = []
## Full arrow descriptions (type, length, layer, lock, ...).
var specs: Array[Dictionary] = []
var holes: Array[Vector2i] = []
var walls: Array[Vector2i] = []
## Each: {"after": int, "width": int, "height": int, "arrows": Array[Dictionary]}
var expansions: Array[Dictionary] = []
