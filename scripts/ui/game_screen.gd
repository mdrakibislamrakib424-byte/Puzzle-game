extends Control
## Main game screen: HUD, board, controls and win/lose overlay.
## All UI is built in code (no manual scene wiring) so it stays easy to review.

const C = preload("res://scripts/core/constants.gd")
const GridModel = preload("res://scripts/grid/grid_model.gd")
const LevelData = preload("res://scripts/grid/level_data.gd")
const LevelLoader = preload("res://scripts/grid/level_loader.gd")
const PuzzleSession = preload("res://scripts/grid/puzzle_session.gd")
const Palette = preload("res://scripts/ui/palette.gd")
const UIFactory = preload("res://scripts/ui/ui_factory.gd")
const BoardView = preload("res://scripts/ui/board_view.gd")
const HeartBar = preload("res://scripts/ui/heart_bar.gd")
const StarBar = preload("res://scripts/ui/star_bar.gd")
const LevelButton = preload("res://scripts/ui/level_button.gd")
const ThemeCard = preload("res://scripts/ui/theme_card.gd")
const ThemeLibrary = preload("res://scripts/ui/theme_library.gd")

const MODE_NAMES: Array[String] = ["NORMAL", "PRACTICE", "NO MISTAKE"]
const MODE_HINTS: Array[String] = ["3 lives, earn stars", "endless lives, no stars", "one life only"]

var _level_id: int = 1
var _available_levels: int = 1
var _session: PuzzleSession
var _mode: PuzzleSession.Mode = PuzzleSession.Mode.NORMAL
var _confirm_tap: bool = false
var _pending_cell: Vector2i = GridModel.NO_CELL

var _board: BoardView
var _hearts: HeartBar
var _practice_label: Label
var _level_label: Label
var _moves_label: Label
var _undo_button: Button
var _mode_button: Button
var _confirm_button: Button
var _overlay: Control
var _overlay_title: Label
var _overlay_subtitle: Label
var _overlay_stars: StarBar
var _retry_button: Button
var _recover_button: Button
var _next_button: Button
var _select_overlay: Control
var _select_grid: GridContainer
var _select_scroll: ScrollContainer
var _settings_overlay: Control
var _file_dialog: FileDialog
var _dim_button: Button
var _background_status: Label
var _home_overlay: Control
var _home_backdrop: ColorRect
var _home_scroll: ScrollContainer
var _home_mode_box: VBoxContainer
var _home_grid: GridContainer
var _home_continue: Button
var _home_texts: Array[Label] = []
var _home_muted: Array[Label] = []


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	resized.connect(queue_redraw)
	_confirm_tap = SaveManager.get_bool(C.SECTION_SETTINGS, "double_tap_confirm", false)
	_available_levels = maxi(LevelLoader.count_available(), 1)
	_build_ui()
	_apply_theme()
	ThemeManager.theme_changed.connect(_on_theme_changed)
	_start_level(_resolve_start_level())
	_open_home()


## Background: the player's picture (dimmed) or the theme gradient with soft glows.
func _draw() -> void:
	var picture: Texture2D = ThemeManager.background
	if picture != null:
		var picture_size: Vector2 = picture.get_size()
		var cover: float = maxf(size.x / picture_size.x, size.y / picture_size.y)
		var drawn: Vector2 = picture_size * cover
		draw_texture_rect(picture, Rect2((size - drawn) * 0.5, drawn), false)
		draw_rect(Rect2(Vector2.ZERO, size), Color(0.0, 0.0, 0.0, ThemeManager.get_dim()))
		return
	var top: Color = ThemeManager.current["bg_top"]
	var bottom: Color = ThemeManager.current["bg_bottom"]
	draw_polygon(
		PackedVector2Array([Vector2.ZERO, Vector2(size.x, 0.0), size, Vector2(0.0, size.y)]),
		PackedColorArray([top, top, bottom, bottom]))
	draw_circle(Vector2(size.x * 0.92, size.y * 0.08), size.x * 0.48, ThemeManager.current["glow_a"])
	draw_circle(Vector2(size.x * 0.04, size.y * 0.96), size.x * 0.55, ThemeManager.current["glow_b"])


func _apply_theme() -> void:
	var over_picture: bool = ThemeManager.has_background()
	var text_color: Color = Palette.TEXT if over_picture else ThemeManager.current["text"]
	var muted_color: Color = Palette.TEXT_MUTED if over_picture else ThemeManager.current["muted"]
	_level_label.add_theme_color_override("font_color", text_color)
	_moves_label.add_theme_color_override("font_color", muted_color)
	if _dim_button != null:
		_dim_button.text = "DIM: %d%%" % roundi(ThemeManager.get_dim() * 100.0)
	if _home_backdrop != null:
		_home_backdrop.color = Palette.BG_DARK if over_picture else ThemeManager.current["bg_top"]
		for label: Label in _home_texts:
			label.add_theme_color_override("font_color", text_color)
		for label: Label in _home_muted:
			label.add_theme_color_override("font_color", muted_color)
	queue_redraw()


func _on_theme_changed() -> void:
	_apply_theme()


# ---------------------------------------------------------------- UI build

func _build_ui() -> void:
	var insets: Vector2 = _safe_insets()
	var margin: MarginContainer = MarginContainer.new()
	add_child(margin)
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	margin.add_theme_constant_override("margin_left", 48)
	margin.add_theme_constant_override("margin_right", 48)
	margin.add_theme_constant_override("margin_top", int(insets.x) + 36)
	margin.add_theme_constant_override("margin_bottom", int(insets.y) + 40)

	var column: VBoxContainer = VBoxContainer.new()
	column.add_theme_constant_override("separation", 24)
	margin.add_child(column)

	# HUD row: level + moves on the left, lives (or PRACTICE) on the right.
	var hud: HBoxContainer = HBoxContainer.new()
	column.add_child(hud)
	var info: VBoxContainer = VBoxContainer.new()
	info.add_theme_constant_override("separation", 4)
	hud.add_child(info)
	_level_label = UIFactory.make_label("LEVEL", 60, Palette.TEXT)
	_moves_label = UIFactory.make_label("", 32, Palette.TEXT_MUTED)
	info.add_child(_level_label)
	info.add_child(_moves_label)
	var spacer: Control = Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hud.add_child(spacer)
	_hearts = HeartBar.new()
	_hearts.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	hud.add_child(_hearts)
	_practice_label = UIFactory.make_label("PRACTICE", 40, Palette.ACCENT)
	_practice_label.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_practice_label.visible = false
	hud.add_child(_practice_label)

	# Board.
	_board = BoardView.new()
	_board.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_board.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_board.custom_minimum_size = Vector2(0.0, 400.0)
	_board.cell_tapped.connect(_on_cell_tapped)
	column.add_child(_board)

	# Controls: undo / restart, then mode / confirm-tap.
	var primary_row: HBoxContainer = _make_row()
	column.add_child(primary_row)
	_undo_button = UIFactory.make_button("UNDO", false)
	_undo_button.custom_minimum_size = Vector2(280.0, 116.0)
	_undo_button.pressed.connect(_on_undo_pressed)
	primary_row.add_child(_undo_button)
	var restart_button: Button = UIFactory.make_button("RESTART", false)
	restart_button.custom_minimum_size = Vector2(280.0, 116.0)
	restart_button.pressed.connect(_on_restart_pressed)
	primary_row.add_child(restart_button)
	var levels_button: Button = UIFactory.make_button("LEVELS", true)
	levels_button.custom_minimum_size = Vector2(280.0, 116.0)
	levels_button.pressed.connect(_open_level_select)
	primary_row.add_child(levels_button)

	var option_row: HBoxContainer = _make_row()
	column.add_child(option_row)
	_mode_button = UIFactory.make_button("", false)
	_mode_button.custom_minimum_size = Vector2(380.0, 92.0)
	_mode_button.add_theme_font_size_override("font_size", 34)
	_mode_button.pressed.connect(_on_mode_pressed)
	option_row.add_child(_mode_button)
	var settings_button: Button = UIFactory.make_button("SETTINGS", false)
	settings_button.custom_minimum_size = Vector2(300.0, 92.0)
	settings_button.add_theme_font_size_override("font_size", 34)
	settings_button.pressed.connect(_open_settings)
	option_row.add_child(settings_button)
	var home_button: Button = UIFactory.make_button("HOME", false)
	home_button.custom_minimum_size = Vector2(220.0, 92.0)
	home_button.add_theme_font_size_override("font_size", 34)
	home_button.pressed.connect(_open_home)
	option_row.add_child(home_button)
	_build_settings()
	_refresh_option_buttons()

	_build_overlay()
	_build_level_select()
	_build_home()
	# Settings must stay reachable from the start page, so it sits on top of it.
	move_child(_settings_overlay, get_child_count() - 1)


func _make_row() -> HBoxContainer:
	var row: HBoxContainer = HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 24)
	return row


func _build_overlay() -> void:
	_overlay = Control.new()
	_overlay.visible = false
	add_child(_overlay)
	_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	var dim: ColorRect = ColorRect.new()
	dim.color = Palette.OVERLAY_DIM
	_overlay.add_child(dim)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	var center: CenterContainer = CenterContainer.new()
	_overlay.add_child(center)
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	var panel: PanelContainer = PanelContainer.new()
	panel.add_theme_stylebox_override("panel",
		UIFactory.make_panel_style(Palette.PANEL, 56, Palette.BOARD_BORDER))
	center.add_child(panel)

	var inner: MarginContainer = MarginContainer.new()
	for side: String in ["margin_left", "margin_right", "margin_top", "margin_bottom"]:
		inner.add_theme_constant_override(side, 56)
	panel.add_child(inner)

	var box: VBoxContainer = VBoxContainer.new()
	box.custom_minimum_size = Vector2(760.0, 0.0)
	box.add_theme_constant_override("separation", 30)
	inner.add_child(box)

	_overlay_title = UIFactory.make_label("", 72, Palette.TEXT, HORIZONTAL_ALIGNMENT_CENTER)
	box.add_child(_overlay_title)
	_overlay_stars = StarBar.new()
	_overlay_stars.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	box.add_child(_overlay_stars)
	_overlay_subtitle = UIFactory.make_label("", 38, Palette.TEXT_MUTED, HORIZONTAL_ALIGNMENT_CENTER)
	_overlay_subtitle.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	box.add_child(_overlay_subtitle)

	var buttons: HBoxContainer = _make_row()
	box.add_child(buttons)
	_retry_button = UIFactory.make_button("RETRY", false)
	_retry_button.custom_minimum_size = Vector2(220.0, 116.0)
	_retry_button.pressed.connect(_on_restart_pressed)
	buttons.add_child(_retry_button)
	_recover_button = UIFactory.make_button("RECOVER", true)
	_recover_button.custom_minimum_size = Vector2(260.0, 116.0)
	_recover_button.pressed.connect(_on_recover_pressed)
	buttons.add_child(_recover_button)
	_next_button = UIFactory.make_button("NEXT", true)
	_next_button.custom_minimum_size = Vector2(220.0, 116.0)
	_next_button.pressed.connect(_on_next_pressed)
	buttons.add_child(_next_button)

	var more: HBoxContainer = _make_row()
	box.add_child(more)
	var overlay_levels: Button = UIFactory.make_button("LEVELS", false)
	overlay_levels.custom_minimum_size = Vector2(300.0, 100.0)
	overlay_levels.pressed.connect(_open_level_select)
	more.add_child(overlay_levels)


## Full-screen settings: themes, background picture, double-tap confirm.
func _build_settings() -> void:
	var insets: Vector2 = _safe_insets()
	_settings_overlay = Control.new()
	_settings_overlay.visible = false
	add_child(_settings_overlay)
	_settings_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	var backdrop: ColorRect = ColorRect.new()
	backdrop.color = Color(Palette.BG_DARK.r, Palette.BG_DARK.g, Palette.BG_DARK.b, 0.98)
	_settings_overlay.add_child(backdrop)
	backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	var margin: MarginContainer = MarginContainer.new()
	_settings_overlay.add_child(margin)
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	margin.add_theme_constant_override("margin_left", 48)
	margin.add_theme_constant_override("margin_right", 48)
	margin.add_theme_constant_override("margin_top", int(insets.x) + 36)
	margin.add_theme_constant_override("margin_bottom", int(insets.y) + 36)

	var column: VBoxContainer = VBoxContainer.new()
	column.add_theme_constant_override("separation", 24)
	margin.add_child(column)

	var header: HBoxContainer = HBoxContainer.new()
	column.add_child(header)
	var title: Label = UIFactory.make_label("SETTINGS", 60, Palette.TEXT)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(title)
	var close_button: Button = UIFactory.make_button("CLOSE", false)
	close_button.custom_minimum_size = Vector2(240.0, 100.0)
	close_button.pressed.connect(_close_settings)
	header.add_child(close_button)

	var scroll: ScrollContainer = ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	column.add_child(scroll)
	var content: VBoxContainer = VBoxContainer.new()
	content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	content.add_theme_constant_override("separation", 22)
	scroll.add_child(content)

	content.add_child(UIFactory.make_label("BOARD AND LINE COLOURS", 36, Palette.TEXT_MUTED))
	var cards: GridContainer = GridContainer.new()
	cards.columns = 3
	cards.add_theme_constant_override("h_separation", 16)
	cards.add_theme_constant_override("v_separation", 16)
	content.add_child(cards)
	for theme_id: String in ThemeLibrary.ORDER:
		var card: ThemeCard = ThemeCard.new()
		cards.add_child(card)
		card.setup(theme_id)
		card.chosen.connect(_on_theme_card_chosen)

	content.add_child(UIFactory.make_label("BACKGROUND PICTURE", 36, Palette.TEXT_MUTED))
	var picture_row: HBoxContainer = _make_row()
	content.add_child(picture_row)
	var pick_button: Button = UIFactory.make_button("PICK IMAGE", true)
	pick_button.custom_minimum_size = Vector2(300.0, 100.0)
	pick_button.pressed.connect(_on_pick_image_pressed)
	picture_row.add_child(pick_button)
	var remove_button: Button = UIFactory.make_button("REMOVE", false)
	remove_button.custom_minimum_size = Vector2(260.0, 100.0)
	remove_button.pressed.connect(_on_remove_background_pressed)
	picture_row.add_child(remove_button)
	_dim_button = UIFactory.make_button("", false)
	_dim_button.custom_minimum_size = Vector2(260.0, 100.0)
	_dim_button.pressed.connect(_on_dim_pressed)
	picture_row.add_child(_dim_button)
	_background_status = UIFactory.make_label("", 30, Palette.TEXT_MUTED)
	_background_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	content.add_child(_background_status)

	content.add_child(UIFactory.make_label("CONTROLS", 36, Palette.TEXT_MUTED))
	_confirm_button = UIFactory.make_button("", false)
	_confirm_button.custom_minimum_size = Vector2(520.0, 100.0)
	_confirm_button.pressed.connect(_on_confirm_pressed)
	content.add_child(_confirm_button)

	_file_dialog = FileDialog.new()
	_file_dialog.access = FileDialog.ACCESS_FILESYSTEM
	_file_dialog.file_mode = FileDialog.FILE_MODE_OPEN_FILE
	_file_dialog.use_native_dialog = true
	_file_dialog.title = "Choose a background picture"
	_file_dialog.filters = PackedStringArray(["*.png, *.jpg, *.jpeg, *.webp, *.bmp ; Pictures"])
	_file_dialog.content_scale_factor = 1.7
	_file_dialog.file_selected.connect(_on_background_chosen)
	add_child(_file_dialog)


func _open_settings() -> void:
	_background_status.text = "Your picture stays on this phone. Pick any photo from the gallery."
	_settings_overlay.visible = true


func _close_settings() -> void:
	_settings_overlay.visible = false


func _on_theme_card_chosen(theme_id: String) -> void:
	ThemeManager.set_theme(theme_id)


func _on_pick_image_pressed() -> void:
	if OS.get_name() == "Android":
		OS.request_permissions()
		var start_dir: String = "/storage/emulated/0"
		for candidate: String in ["/storage/emulated/0/DCIM", "/storage/emulated/0/Pictures"]:
			if DirAccess.dir_exists_absolute(candidate):
				start_dir = candidate
				break
		_file_dialog.current_dir = start_dir
	else:
		_file_dialog.current_dir = OS.get_system_dir(OS.SYSTEM_DIR_PICTURES)
	_file_dialog.popup_centered_ratio(0.94)


func _on_background_chosen(path: String) -> void:
	var err: Error = ThemeManager.set_background_from_path(path)
	if err == OK:
		_background_status.text = "Background set."
	else:
		_background_status.text = "Could not open that picture. Allow photo access in the phone settings and try another file."


func _on_remove_background_pressed() -> void:
	ThemeManager.clear_background()
	_background_status.text = "Background removed."


func _on_dim_pressed() -> void:
	ThemeManager.cycle_dim()


## Full-screen level list: every level can be opened (see Constants.LEVEL_LOCKING).
func _build_level_select() -> void:
	var insets: Vector2 = _safe_insets()
	_select_overlay = Control.new()
	_select_overlay.visible = false
	add_child(_select_overlay)
	_select_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	var backdrop: ColorRect = ColorRect.new()
	backdrop.color = Color(Palette.BG_DARK.r, Palette.BG_DARK.g, Palette.BG_DARK.b, 0.97)
	_select_overlay.add_child(backdrop)
	backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	var margin: MarginContainer = MarginContainer.new()
	_select_overlay.add_child(margin)
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	margin.add_theme_constant_override("margin_left", 48)
	margin.add_theme_constant_override("margin_right", 48)
	margin.add_theme_constant_override("margin_top", int(insets.x) + 36)
	margin.add_theme_constant_override("margin_bottom", int(insets.y) + 36)

	var column: VBoxContainer = VBoxContainer.new()
	column.add_theme_constant_override("separation", 28)
	margin.add_child(column)

	var header: HBoxContainer = HBoxContainer.new()
	column.add_child(header)
	var title: Label = UIFactory.make_label("SELECT LEVEL", 60, Palette.TEXT)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(title)
	var close_button: Button = UIFactory.make_button("CLOSE", false)
	close_button.custom_minimum_size = Vector2(240.0, 100.0)
	close_button.pressed.connect(_close_level_select)
	header.add_child(close_button)

	_select_scroll = ScrollContainer.new()
	_select_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_select_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	column.add_child(_select_scroll)

	_select_grid = GridContainer.new()
	_select_grid.columns = 5
	_select_grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_select_grid.add_theme_constant_override("h_separation", 16)
	_select_grid.add_theme_constant_override("v_separation", 16)
	_select_scroll.add_child(_select_grid)


# --------------------------------------------------------------- start page

## First page: how to play (mode), board colours, then the level list.
func _build_home() -> void:
	var insets: Vector2 = _safe_insets()
	_home_overlay = Control.new()
	add_child(_home_overlay)
	_home_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	_home_backdrop = ColorRect.new()
	_home_backdrop.color = Palette.BG_DARK
	_home_overlay.add_child(_home_backdrop)
	_home_backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	var margin: MarginContainer = MarginContainer.new()
	_home_overlay.add_child(margin)
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	margin.add_theme_constant_override("margin_left", 48)
	margin.add_theme_constant_override("margin_right", 48)
	margin.add_theme_constant_override("margin_top", int(insets.x) + 36)
	margin.add_theme_constant_override("margin_bottom", int(insets.y) + 36)

	_home_scroll = ScrollContainer.new()
	_home_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_home_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	margin.add_child(_home_scroll)

	var content: VBoxContainer = VBoxContainer.new()
	content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	content.add_theme_constant_override("separation", 26)
	_home_scroll.add_child(content)

	var title: Label = UIFactory.make_label(C.APP_NAME, 84, Palette.TEXT, HORIZONTAL_ALIGNMENT_CENTER)
	content.add_child(title)
	_home_texts.append(title)
	var tagline: Label = UIFactory.make_label("Tap the arrows in the right order", 34, Palette.TEXT_MUTED,
		HORIZONTAL_ALIGNMENT_CENTER)
	content.add_child(tagline)
	_home_muted.append(tagline)

	_home_continue = UIFactory.make_button("", true)
	_home_continue.custom_minimum_size = Vector2(0.0, 132.0)
	_home_continue.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_home_continue.pressed.connect(_close_home)
	content.add_child(_home_continue)

	content.add_child(_make_home_heading("1.  HOW DO YOU WANT TO PLAY?"))
	_home_mode_box = VBoxContainer.new()
	_home_mode_box.add_theme_constant_override("separation", 14)
	content.add_child(_home_mode_box)

	content.add_child(_make_home_heading("2.  BOARD AND LINE COLOURS"))
	var cards: GridContainer = GridContainer.new()
	cards.columns = 3
	cards.add_theme_constant_override("h_separation", 16)
	cards.add_theme_constant_override("v_separation", 16)
	content.add_child(cards)
	for theme_id: String in ThemeLibrary.ORDER:
		var card: ThemeCard = ThemeCard.new()
		cards.add_child(card)
		card.setup(theme_id)
		card.chosen.connect(_on_theme_card_chosen)
	var more_button: Button = UIFactory.make_button("BACKGROUND PICTURE AND MORE", false)
	more_button.custom_minimum_size = Vector2(0.0, 100.0)
	more_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	more_button.add_theme_font_size_override("font_size", 34)
	more_button.pressed.connect(_open_settings)
	content.add_child(more_button)

	content.add_child(_make_home_heading("3.  SELECT LEVEL"))
	_home_grid = GridContainer.new()
	_home_grid.columns = 5
	_home_grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_home_grid.add_theme_constant_override("h_separation", 16)
	_home_grid.add_theme_constant_override("v_separation", 16)
	content.add_child(_home_grid)


func _make_home_heading(text: String) -> Label:
	var label: Label = UIFactory.make_label(text, 38, Palette.TEXT_MUTED)
	_home_muted.append(label)
	return label


func _refresh_home_modes() -> void:
	for child: Node in _home_mode_box.get_children():
		_home_mode_box.remove_child(child)
		child.queue_free()
	for index: int in MODE_NAMES.size():
		var button: Button = UIFactory.make_button("%s   -   %s" % [MODE_NAMES[index], MODE_HINTS[index]], index == _mode)
		button.custom_minimum_size = Vector2(0.0, 112.0)
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		button.add_theme_font_size_override("font_size", 36)
		button.pressed.connect(_on_home_mode_chosen.bind(index))
		_home_mode_box.add_child(button)


func _refresh_home() -> void:
	_home_continue.text = "CONTINUE   LEVEL %d" % _level_id
	_refresh_home_modes()
	for child: Node in _home_grid.get_children():
		_home_grid.remove_child(child)
		child.queue_free()
	var unlocked: int = SaveManager.get_int(C.SECTION_PROGRESS, "unlocked_level", 1)
	var stored: Variant = SaveManager.get_value(C.SECTION_PROGRESS, "stars", {})
	var stars: Dictionary = stored if stored is Dictionary else {}
	for id: int in range(1, _available_levels + 1):
		var button: LevelButton = LevelButton.new()
		_home_grid.add_child(button)
		var is_locked: bool = C.LEVEL_LOCKING and id > unlocked
		button.setup(id, int(stars.get(str(id), 0)), is_locked, id == _level_id)
		button.selected.connect(_on_home_level_selected)


func _open_home() -> void:
	_refresh_home()
	_overlay.visible = false
	_home_overlay.visible = true
	_home_scroll.scroll_vertical = 0


func _close_home() -> void:
	_home_overlay.visible = false
	if _session != null and _session.state != PuzzleSession.State.PLAYING:
		_overlay.visible = true


func _on_home_mode_chosen(index: int) -> void:
	_mode = index as PuzzleSession.Mode
	_refresh_option_buttons()
	_start_level(_level_id)
	_refresh_home_modes()


func _on_home_level_selected(level_id: int) -> void:
	_home_overlay.visible = false
	_start_level(level_id)


# ------------------------------------------------------------- game flow

func _resolve_start_level() -> int:
	var unlocked: int = SaveManager.get_int(C.SECTION_PROGRESS, "unlocked_level", 1)
	return clampi(unlocked, 1, _available_levels)


func _start_level(level_id: int) -> void:
	var level: LevelData = LevelLoader.load_level(level_id)
	if level == null:
		_level_label.text = "LEVEL ERROR"
		return
	var session: PuzzleSession = PuzzleSession.new()
	var err: Error = session.start(level, _mode)
	if err != OK:
		Log.error("GameScreen", "Level %d failed to start (%s)" % [level_id, error_string(err)])
		_level_label.text = "LEVEL ERROR"
		return

	_level_id = level_id
	_session = session
	_pending_cell = GridModel.NO_CELL
	_session.state_changed.connect(_on_state_changed)
	_board.bind_session(_session)
	_overlay.visible = false
	GameManager.change_state(GameManager.GameState.PLAYING)
	_refresh_hud()


func _refresh_hud() -> void:
	if _session == null:
		return
	_level_label.text = "LEVEL %d" % _level_id
	var text: String = "MOVES %d    LEFT %d" % [_session.moves, _session.model.arrow_count()]
	if _session.model.special_total > 0:
		text += "    GEMS %d/%d" % [_session.model.specials_removed, _session.model.special_total]
	_moves_label.text = text
	_hearts.visible = not _session.has_infinite_lives()
	_practice_label.visible = _session.has_infinite_lives()
	_hearts.set_lives(_session.lives, _session.max_lives)
	_undo_button.disabled = not _session.can_undo()


func _refresh_option_buttons() -> void:
	_mode_button.text = "MODE: %s" % MODE_NAMES[_mode]
	_confirm_button.text = "DOUBLE TAP: %s" % ("ON" if _confirm_tap else "OFF")


func _on_cell_tapped(cell: Vector2i) -> void:
	if _session == null:
		return
	# Optional safety: first tap selects, second tap on the same arrow confirms.
	if _confirm_tap:
		if _pending_cell != cell:
			_pending_cell = cell
			_board.set_selected(cell)
			_vibrate(8)
			return
		_pending_cell = GridModel.NO_CELL
		_board.clear_selection()

	var result: int = _session.tap(cell)
	if result == GridModel.MoveResult.BLOCKED or result == GridModel.MoveResult.WRONG_ORDER:
		_vibrate(45)
	elif result == GridModel.MoveResult.EXITED:
		_vibrate(15)
	elif result != GridModel.MoveResult.INVALID:
		_vibrate(10)
	_refresh_hud()


func _on_undo_pressed() -> void:
	if _session != null and _session.undo():
		_pending_cell = GridModel.NO_CELL
		_board.clear_selection()
		_vibrate(10)
		_refresh_hud()


func _on_restart_pressed() -> void:
	_start_level(_level_id)


func _on_next_pressed() -> void:
	_start_level(mini(_level_id + 1, _available_levels))


func _on_recover_pressed() -> void:
	if _session != null and _session.recover():
		_overlay.visible = false
		_refresh_hud()


func _on_mode_pressed() -> void:
	_mode = ((_mode + 1) % MODE_NAMES.size()) as PuzzleSession.Mode
	_refresh_option_buttons()
	_start_level(_level_id)


func _on_confirm_pressed() -> void:
	_confirm_tap = not _confirm_tap
	SaveManager.set_value(C.SECTION_SETTINGS, "double_tap_confirm", _confirm_tap)
	SaveManager.save_if_dirty()
	_pending_cell = GridModel.NO_CELL
	_board.clear_selection()
	_refresh_option_buttons()


func _open_level_select() -> void:
	for child: Node in _select_grid.get_children():
		child.queue_free()
	var unlocked: int = SaveManager.get_int(C.SECTION_PROGRESS, "unlocked_level", 1)
	var stored: Variant = SaveManager.get_value(C.SECTION_PROGRESS, "stars", {})
	var stars: Dictionary = stored if stored is Dictionary else {}
	for id: int in range(1, _available_levels + 1):
		var button: LevelButton = LevelButton.new()
		_select_grid.add_child(button)
		var is_locked: bool = C.LEVEL_LOCKING and id > unlocked
		button.setup(id, int(stars.get(str(id), 0)), is_locked, id == _level_id)
		button.selected.connect(_on_level_selected)
	_overlay.visible = false
	_select_overlay.visible = true
	# Scroll so the current level is in view.
	await get_tree().process_frame
	var row: int = floori(float(_level_id - 1) / 5.0)
	_select_scroll.scroll_vertical = maxi(row * 166 - 300, 0)


func _close_level_select() -> void:
	_select_overlay.visible = false
	if _session != null and _session.state != PuzzleSession.State.PLAYING:
		_overlay.visible = true


func _on_level_selected(level_id: int) -> void:
	_select_overlay.visible = false
	_start_level(level_id)


func _notification(what: int) -> void:
	# Android back button closes the level list.
	if what == NOTIFICATION_WM_GO_BACK_REQUEST:
		if _settings_overlay != null and _settings_overlay.visible:
			_close_settings()
		elif _select_overlay != null and _select_overlay.visible:
			_close_level_select()
		elif _home_overlay != null and _home_overlay.visible and _session != null:
			_close_home()


func _on_state_changed(new_state: int) -> void:
	var session: PuzzleSession = _session
	if new_state == PuzzleSession.State.WON:
		_record_win()
		await get_tree().create_timer(0.75).timeout
	elif new_state == PuzzleSession.State.LOST:
		_record_loss()
		await get_tree().create_timer(0.95).timeout
	else:
		return
	# Ignore if the player restarted or recovered while the delay was running.
	if session != _session or _session.state == PuzzleSession.State.PLAYING:
		return
	_show_overlay()


func _show_overlay() -> void:
	var won: bool = _session.state == PuzzleSession.State.WON
	var practice: bool = _session.mode == PuzzleSession.Mode.PRACTICE
	if won:
		_overlay_title.text = "PRACTICE DONE" if practice else "LEVEL CLEARED"
	else:
		_overlay_title.text = "OUT OF LIVES"
	_overlay_stars.set_stars(_session.star_rating())
	_overlay_stars.visible = not practice
	var has_next: bool = won and _level_id < _available_levels
	if won:
		_overlay_subtitle.text = "%d moves  /  %d mistakes" % [_session.moves, _session.mistakes]
		if _session.model.special_total > 0:
			_overlay_subtitle.text += "\nGems %d/%d" % [_session.model.specials_removed, _session.model.special_total]
		if not has_next:
			_overlay_subtitle.text += "\nMore levels are coming soon!"
	else:
		_overlay_subtitle.text = "So close. Recover for one more life, or try again!"
	_next_button.visible = has_next
	_recover_button.visible = _session.can_recover()
	_overlay.visible = true


# --------------------------------------------------------------- progress

func _record_win() -> void:
	if _session.mode == PuzzleSession.Mode.PRACTICE:
		return  # Practice never changes progress or stars.
	var unlocked: int = maxi(SaveManager.get_int(C.SECTION_PROGRESS, "unlocked_level", 1), _level_id + 1)
	SaveManager.set_value(C.SECTION_PROGRESS, "unlocked_level", unlocked)

	var stars: Dictionary = {}
	var stored: Variant = SaveManager.get_value(C.SECTION_PROGRESS, "stars", {})
	if stored is Dictionary:
		stars = stored
	var key: String = str(_level_id)
	stars[key] = maxi(int(stars.get(key, 0)), _session.star_rating())
	SaveManager.set_value(C.SECTION_PROGRESS, "stars", stars)

	_add_stat("total_wins", 1)
	_add_stat("total_moves", _session.moves)
	_add_stat("total_gems", _session.model.specials_removed)
	var err: Error = SaveManager.save_game()
	if err != OK:
		Log.warn("GameScreen", "Could not save progress (%s)" % error_string(err))


func _record_loss() -> void:
	if _session.mode == PuzzleSession.Mode.PRACTICE:
		return
	_add_stat("total_failures", 1)
	_add_stat("total_moves", _session.moves)
	SaveManager.save_if_dirty()


func _add_stat(stat_key: String, amount: int) -> void:
	SaveManager.set_value(C.SECTION_STATS, stat_key,
		SaveManager.get_int(C.SECTION_STATS, stat_key, 0) + amount)


# ---------------------------------------------------------------- helpers

func _vibrate(duration_ms: int) -> void:
	if SaveManager.get_bool(C.SECTION_SETTINGS, "haptics_enabled", true):
		Input.vibrate_handheld(duration_ms)


## (top, bottom) safe-area insets in design pixels (notch / gesture bar).
func _safe_insets() -> Vector2:
	var window_height: int = DisplayServer.window_get_size().y
	if window_height <= 0:
		return Vector2(24.0, 24.0)
	var safe: Rect2i = DisplayServer.get_display_safe_area()
	var scale_y: float = get_viewport_rect().size.y / float(window_height)
	var top: float = float(safe.position.y) * scale_y
	var bottom: float = maxf(float(window_height - (safe.position.y + safe.size.y)), 0.0) * scale_y
	return Vector2(clampf(top, 0.0, 200.0), clampf(bottom, 0.0, 200.0))
