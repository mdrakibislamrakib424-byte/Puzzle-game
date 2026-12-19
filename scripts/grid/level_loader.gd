extends RefCounted
## Loads level JSON files. See docs/LEVEL_FORMAT.md for the format.

const LevelData = preload("res://scripts/grid/level_data.gd")

const LEVELS_PER_WORLD: int = 50
const MAX_LEVELS: int = 500
const PATH_FORMAT: String = "res://data/levels/world_%02d/level_%03d.json"
const KNOWN_TYPES: Array[String] = [
	"normal", "curved", "double", "rotating", "moving", "explosive", "special",
]


static func path_for(level_id: int) -> String:
	var world: int = floori(float(level_id - 1) / float(LEVELS_PER_WORLD)) + 1
	return PATH_FORMAT % [world, level_id]


static func level_exists(level_id: int) -> bool:
	return level_id >= 1 and FileAccess.file_exists(path_for(level_id))


## Number of consecutive levels available starting at level 1.
static func count_available() -> int:
	var count: int = 0
	while count < MAX_LEVELS and level_exists(count + 1):
		count += 1
	return count


## Returns null (and logs) if the file is missing or invalid.
static func load_level(level_id: int) -> LevelData:
	var path: String = path_for(level_id)
	if not FileAccess.file_exists(path):
		Log.error("LevelLoader", "Level file missing: %s" % path)
		return null
	var json: JSON = JSON.new()
	if json.parse(FileAccess.get_file_as_string(path)) != OK or not (json.data is Dictionary):
		Log.error("LevelLoader", "Invalid JSON in %s" % path)
		return null
	var level: LevelData = parse_dictionary(json.data)
	if level == null:
		Log.error("LevelLoader", "Invalid level data in %s" % path)
	return level


## Validates and converts a raw dictionary. Returns null if anything is wrong.
static func parse_dictionary(raw: Dictionary) -> LevelData:
	for key: String in ["id", "width", "height", "arrows"]:
		if not raw.has(key):
			return null
	if not (raw["arrows"] is Array):
		return null

	var level: LevelData = LevelData.new()
	level.id = int(raw["id"])
	level.world = int(raw.get("world", 1))
	level.level_name = str(raw.get("name", ""))
	level.difficulty = str(raw.get("difficulty", "beginner"))
	level.width = int(raw["width"])
	level.height = int(raw["height"])
	level.lives = int(raw.get("lives", 3))
	level.par_moves = int(raw.get("par_moves", 0))
	level.ordered_colors = bool(raw.get("ordered_colors", false))
	if level.width <= 0 or level.height <= 0 or level.lives <= 0:
		return null

	for entry: Variant in raw["arrows"]:
		var spec: Dictionary = parse_arrow(entry)
		if spec.is_empty():
			return null
		level.specs.append(spec)
		level.arrows.append(Vector3i(int(spec["x"]), int(spec["y"]), int(spec["dir"])))

	if not _read_cells(raw.get("holes", []), level.holes):
		return null
	if not _read_cells(raw.get("walls", []), level.walls):
		return null

	var expansions: Variant = raw.get("expansions", [])
	if not (expansions is Array):
		return null
	for item: Variant in expansions:
		if not (item is Dictionary) or not (item as Dictionary).has("after"):
			return null
		var info: Dictionary = item
		var new_arrows: Array[Dictionary] = []
		var raw_new: Variant = info.get("arrows", [])
		if not (raw_new is Array):
			return null
		for entry: Variant in raw_new:
			var spec: Dictionary = parse_arrow(entry)
			if spec.is_empty():
				return null
			new_arrows.append(spec)
		level.expansions.append({
			"after": int(info["after"]),
			"width": int(info.get("width", level.width)),
			"height": int(info.get("height", level.height)),
			"arrows": new_arrows,
		})
	return level


## Converts [x, y, dir] or an object into a normalised spec. Empty dictionary = invalid.
static func parse_arrow(entry: Variant) -> Dictionary:
	if entry is Array:
		var values: Array = entry
		if values.size() != 3:
			return {}
		return {"x": int(values[0]), "y": int(values[1]), "dir": int(values[2]), "type": "normal"}
	if entry is Dictionary:
		var raw: Dictionary = entry
		for key: String in ["x", "y", "dir"]:
			if not raw.has(key):
				return {}
		var kind: String = str(raw.get("type", "normal"))
		if not (kind in KNOWN_TYPES):
			return {}
		var spec: Dictionary = raw.duplicate()
		spec["x"] = int(raw["x"])
		spec["y"] = int(raw["y"])
		spec["dir"] = int(raw["dir"])
		spec["type"] = kind
		if raw.has("body"):
			if not (raw["body"] is Array):
				return {}
			var clean_body: Array = []
			for item: Variant in raw["body"]:
				if not (item is Array) or (item as Array).size() != 2:
					return {}
				var pair: Array = item
				clean_body.append([int(pair[0]), int(pair[1])])
			spec["body"] = clean_body
		return spec
	return {}


static func _read_cells(raw: Variant, target: Array[Vector2i]) -> bool:
	if not (raw is Array):
		return false
	for item: Variant in raw:
		if not (item is Array) or (item as Array).size() != 2:
			return false
		var pair: Array = item
		target.append(Vector2i(int(pair[0]), int(pair[1])))
	return true
