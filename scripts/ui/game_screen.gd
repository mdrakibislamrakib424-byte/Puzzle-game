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

const MODE_NAMES: Array[String] = ["NORMAL", "PRACTICE", "NO MISTAKE"]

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


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	resized.connect(queue_redraw)
	_confirm_tap = SaveManager.get_bool(C.SECTION_SETTINGS, "double_tap_confirm", false)
	_available_levels = maxi(LevelLoader.count_available(), 1)
	_build_ui()
	_start_level(_resolve_start_level())


## Background: vertical gradient with two soft glows.
func _draw() -> void:
	var top: Color = Palette.BG_TOP
	var bottom: Color = Palette.BG_BOTTOM
	draw_polygon(
		PackedVector2Array([Vector2.ZERO, Vector2(size.x, 0.0), size, Vector2(0.0, size.y)]),
		PackedColorArray([top, top, bottom, bottom]))
	draw_circle(Vector2(size.x * 0.92, size.y * 0.08), size.x * 0.48, Palette.GLOW_A)
	draw_circle(Vector2(size.x * 0.04, size.y * 0.96), size.x * 0.55, Palette.GLOW_B)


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
	_undo_button.pressed.connect(_on_undo_pressed)
	primary_row.add_child(_undo_button)
	var restart_button: Button = UIFactory.make_button("RESTART", false)
	restart_button.pressed.connect(_on_restart_pressed)
	primary_row.add_child(restart_button)

	var option_row: HBoxContainer = _make_row()
	column.add_child(option_row)
	_mode_button = UIFactory.make_button("", false)
	_mode_button.custom_minimum_size = Vector2(440.0, 92.0)
	_mode_button.add_theme_font_size_override("font_size", 34)
	_mode_button.pressed.connect(_on_mode_pressed)
	option_row.add_child(_mode_button)
	_confirm_button = UIFactory.make_button("", false)
	_confirm_button.custom_minimum_size = Vector2(440.0, 92.0)
	_confirm_button.add_theme_font_size_override("font_size", 34)
	_confirm_button.pressed.connect(_on_confirm_pressed)
	option_row.add_child(_confirm_button)
	_refresh_option_buttons()

	_build_overlay()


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
