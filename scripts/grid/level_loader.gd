extends RefCounted
## Loads level JSON files. See docs/LEVEL_FORMAT.md for the format.

const LevelData = preload("res://scripts/grid/level_data.gd")

const LEVELS_PER_WORLD: int = 50
const MAX_LEVELS: int = 500
const PATH_FORMAT: String = "res://data/levels/world_%02d/level_%03d.json"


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
	var entries: Variant = raw["arrows"]
	if not (entries is Array):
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
	if level.width <= 0 or level.height <= 0 or level.lives <= 0:
		return null

	for entry: Variant in entries:
		if not (entry is Array) or (entry as Array).size() != 3:
			return null
		var values: Array = entry
		level.arrows.append(Vector3i(int(values[0]), int(values[1]), int(values[2])))
	return level
