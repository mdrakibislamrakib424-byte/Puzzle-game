extends Control
## Boot scene: shows the app name/version, then moves the game to MENU.
## Shows the splash, then opens the game scene (real menu flow arrives in Phase 07).

const C = preload("res://scripts/core/constants.gd")

const GAME_SCENE: String = "res://scenes/game/game.tscn"
const SPLASH_SECONDS: float = 1.2


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)

	var label: Label = Label.new()
	label.set_anchors_preset(Control.PRESET_FULL_RECT)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size", 64)
	label.text = "%s\nv%s" % [C.APP_NAME, GameManager.get_app_version()]
	add_child(label)

	Log.info("Boot", "Boot complete")
	GameManager.change_state(GameManager.GameState.MENU)

	await get_tree().create_timer(SPLASH_SECONDS).timeout
	var err: Error = get_tree().change_scene_to_file(GAME_SCENE)
	if err != OK:
		Log.error("Boot", "Cannot open game scene (%s)" % error_string(err))
