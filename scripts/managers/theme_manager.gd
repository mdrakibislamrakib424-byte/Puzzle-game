extends Node
## Current colour theme and optional custom background picture (autoload "ThemeManager").
## The chosen theme and background are saved through SaveManager.

const C = preload("res://scripts/core/constants.gd")
const ThemeLibrary = preload("res://scripts/ui/theme_library.gd")

const BACKGROUND_PATH: String = "user://custom_background.jpg"
const MAX_BACKGROUND_SIDE: int = 1920
const DIM_STEPS: Array[float] = [0.0, 0.15, 0.30, 0.45, 0.60]

signal theme_changed

var current_id: String = ThemeLibrary.DEFAULT_ID
var current: Dictionary = {}
var background: Texture2D = null


func _ready() -> void:
	current_id = str(SaveManager.get_value(C.SECTION_SETTINGS, "theme", ThemeLibrary.DEFAULT_ID))
	current = ThemeLibrary.get_theme(current_id)
	_load_background()


func set_theme(id: String) -> void:
	current_id = id if ThemeLibrary.ORDER.has(id) else ThemeLibrary.DEFAULT_ID
	current = ThemeLibrary.get_theme(current_id)
	SaveManager.set_value(C.SECTION_SETTINGS, "theme", current_id)
	SaveManager.save_if_dirty()
	theme_changed.emit()


func has_background() -> bool:
	return background != null


## Loads any PNG/JPG/WEBP/BMP, shrinks it to a sensible size and keeps a private copy.
func set_background_from_path(path: String) -> Error:
	var image: Image = Image.load_from_file(path)
	if image == null or image.is_empty():
		Log.warn("ThemeManager", "Could not read image: %s" % path)
		return ERR_FILE_CORRUPT
	var largest: int = maxi(image.get_width(), image.get_height())
	if largest > MAX_BACKGROUND_SIDE:
		var factor: float = float(MAX_BACKGROUND_SIDE) / float(largest)
		image.resize(maxi(int(image.get_width() * factor), 1), maxi(int(image.get_height() * factor), 1),
			Image.INTERPOLATE_BILINEAR)
	var err: Error = image.save_jpg(BACKGROUND_PATH, 0.9)
	if err != OK:
		return err
	background = ImageTexture.create_from_image(image)
	SaveManager.set_value(C.SECTION_SETTINGS, "custom_background", true)
	SaveManager.save_if_dirty()
	theme_changed.emit()
	return OK


func clear_background() -> void:
	if FileAccess.file_exists(BACKGROUND_PATH):
		DirAccess.remove_absolute(BACKGROUND_PATH)
	background = null
	SaveManager.set_value(C.SECTION_SETTINGS, "custom_background", false)
	SaveManager.save_if_dirty()
	theme_changed.emit()


func get_dim() -> float:
	return clampf(float(SaveManager.get_value(C.SECTION_SETTINGS, "bg_dim", 0.25)), 0.0, 0.8)


## Cycles through 0 / 15 / 30 / 45 / 60 % darkening of the background picture.
func cycle_dim() -> float:
	var next_value: float = DIM_STEPS[0]
	for step: float in DIM_STEPS:
		if step > get_dim() + 0.01:
			next_value = step
			break
	SaveManager.set_value(C.SECTION_SETTINGS, "bg_dim", next_value)
	SaveManager.save_if_dirty()
	theme_changed.emit()
	return next_value


func _load_background() -> void:
	if not FileAccess.file_exists(BACKGROUND_PATH):
		return
	var image: Image = Image.load_from_file(BACKGROUND_PATH)
	if image != null and not image.is_empty():
		background = ImageTexture.create_from_image(image)
