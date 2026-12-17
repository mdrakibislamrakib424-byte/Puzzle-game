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
var arrows: Array[Vector3i] = []
