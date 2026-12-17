extends RefCounted
## Builds consistently styled UI controls (labels, buttons, panels).

const Palette = preload("res://scripts/ui/palette.gd")


static func make_label(text: String, font_size: int, color: Color,
		align: HorizontalAlignment = HORIZONTAL_ALIGNMENT_LEFT) -> Label:
	var label: Label = Label.new()
	label.text = text
	label.horizontal_alignment = align
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	return label


## primary = gold call-to-action, otherwise a neutral raised button.
static func make_button(text: String, primary: bool) -> Button:
	var button: Button = Button.new()
	button.text = text
	button.custom_minimum_size = Vector2(300.0, 116.0)
	button.focus_mode = Control.FOCUS_NONE

	var base: Color = Palette.ACCENT if primary else Palette.PANEL_LIGHT
	var text_color: Color = Palette.BG_DARK if primary else Palette.TEXT
	button.add_theme_font_size_override("font_size", 42)
	button.add_theme_color_override("font_color", text_color)
	button.add_theme_color_override("font_hover_color", text_color)
	button.add_theme_color_override("font_pressed_color", text_color)
	button.add_theme_color_override("font_disabled_color", Palette.TEXT_MUTED)
	button.add_theme_stylebox_override("normal", _button_style(base))
	button.add_theme_stylebox_override("hover", _button_style(base.lightened(0.08)))
	button.add_theme_stylebox_override("pressed", _button_style(base.darkened(0.15)))
	button.add_theme_stylebox_override("disabled", _button_style(Palette.PANEL))
	return button


static func make_panel_style(fill: Color, radius: int, border: Color) -> StyleBoxFlat:
	var style: StyleBoxFlat = StyleBoxFlat.new()
	style.bg_color = fill
	style.set_corner_radius_all(radius)
	style.set_border_width_all(4)
	style.border_color = border
	style.anti_aliasing = true
	style.shadow_color = Color(0.0, 0.0, 0.0, 0.45)
	style.shadow_size = 24
	style.shadow_offset = Vector2(0.0, 12.0)
	return style


static func _button_style(color: Color) -> StyleBoxFlat:
	var style: StyleBoxFlat = StyleBoxFlat.new()
	style.bg_color = color
	style.set_corner_radius_all(34)
	style.anti_aliasing = true
	style.border_width_bottom = 8
	style.border_color = color.darkened(0.35)
	style.shadow_color = Color(0.0, 0.0, 0.0, 0.30)
	style.shadow_size = 10
	style.shadow_offset = Vector2(0.0, 6.0)
	style.set_content_margin_all(18.0)
	return style
