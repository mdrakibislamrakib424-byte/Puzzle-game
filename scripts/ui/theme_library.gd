extends RefCounted
## Colour themes: board, line colours, page background and text colours.
## To add a theme, add an entry in _all() and its id to ORDER.

const DEFAULT_ID: String = "paper"
const ORDER: Array[String] = ["paper", "night", "ocean", "forest", "sunset", "graphite"]


static func get_theme(id: String) -> Dictionary:
	var themes: Dictionary = _all()
	if themes.has(id):
		return themes[id]
	return themes[DEFAULT_ID]


static func _all() -> Dictionary:
	return {
		"paper": {
			"name": "Paper", "flat": true, "mono": true, "line_width": 0.12,
			"board_fill": Color.html("FFFFFF"), "board_border": Color.html("D5DAEA"),
			"dot": Color(0.62, 0.68, 0.84, 0.55), "shadow": Color(0.1, 0.15, 0.4, 0.14),
			"bg_top": Color.html("F4F6FC"), "bg_bottom": Color.html("E4E9F6"),
			"glow_a": Color(1.0, 1.0, 1.0, 0.0), "glow_b": Color(1.0, 1.0, 1.0, 0.0),
			"text": Color.html("15193D"), "muted": Color.html("5E6794"),
			"accent": Color.html("2F7BFF"), "lines": [Color.html("1A2150")],
		},
		"night": {
			"name": "Night", "flat": false, "mono": false, "line_width": 0.22,
			"board_fill": Color.html("171B3B"), "board_border": Color.html("323B80"),
			"dot": Color(0.56, 0.63, 0.84, 0.20), "shadow": Color(0.0, 0.0, 0.0, 0.35),
			"bg_top": Color.html("0E1126"), "bg_bottom": Color.html("1D2352"),
			"glow_a": Color(0.357, 0.424, 1.0, 0.07), "glow_b": Color(1.0, 0.42, 0.54, 0.05),
			"text": Color.html("EAF0FF"), "muted": Color.html("8FA0D6"),
			"accent": Color.html("FFC857"),
			"lines": [Color.html("FF6B8A"), Color.html("FFB547"), Color.html("3FD2C0"),
				Color.html("6F9BFF"), Color.html("B388FF"), Color.html("58E6A0")],
		},
		"ocean": {
			"name": "Ocean", "flat": true, "mono": false, "line_width": 0.13,
			"board_fill": Color.html("F3FAFF"), "board_border": Color.html("B9DDF0"),
			"dot": Color(0.45, 0.70, 0.86, 0.5), "shadow": Color(0.0, 0.25, 0.4, 0.16),
			"bg_top": Color.html("D9EFFA"), "bg_bottom": Color.html("A9D4EC"),
			"glow_a": Color(1.0, 1.0, 1.0, 0.0), "glow_b": Color(1.0, 1.0, 1.0, 0.0),
			"text": Color.html("0A2B40"), "muted": Color.html("3C6A86"),
			"accent": Color.html("FF8A3D"),
			"lines": [Color.html("0B5C8A"), Color.html("137BA8"), Color.html("0E7F8C")],
		},
		"forest": {
			"name": "Forest", "flat": true, "mono": false, "line_width": 0.13,
			"board_fill": Color.html("FBF8EE"), "board_border": Color.html("D8D2B4"),
			"dot": Color(0.62, 0.60, 0.40, 0.5), "shadow": Color(0.2, 0.2, 0.05, 0.16),
			"bg_top": Color.html("E6EEDA"), "bg_bottom": Color.html("C6D9B0"),
			"glow_a": Color(1.0, 1.0, 1.0, 0.0), "glow_b": Color(1.0, 1.0, 1.0, 0.0),
			"text": Color.html("1D3A22"), "muted": Color.html("4F6B4D"),
			"accent": Color.html("D9482B"),
			"lines": [Color.html("2D5A3A"), Color.html("7A5A2C"), Color.html("3F7F4F"), Color.html("9A6A2A")],
		},
		"sunset": {
			"name": "Sunset", "flat": true, "mono": false, "line_width": 0.13,
			"board_fill": Color.html("FFF6EF"), "board_border": Color.html("F0CBB6"),
			"dot": Color(0.85, 0.55, 0.42, 0.5), "shadow": Color(0.4, 0.1, 0.05, 0.16),
			"bg_top": Color.html("FFE4D4"), "bg_bottom": Color.html("F4B49A"),
			"glow_a": Color(1.0, 1.0, 1.0, 0.0), "glow_b": Color(1.0, 1.0, 1.0, 0.0),
			"text": Color.html("45201F"), "muted": Color.html("8A4B43"),
			"accent": Color.html("2B6CB0"),
			"lines": [Color.html("A8323F"), Color.html("D9652F"), Color.html("6E2B5C"), Color.html("C0452A")],
		},
		"graphite": {
			"name": "Graphite", "flat": true, "mono": true, "line_width": 0.12,
			"board_fill": Color.html("25262B"), "board_border": Color.html("3A3C44"),
			"dot": Color(1.0, 1.0, 1.0, 0.13), "shadow": Color(0.0, 0.0, 0.0, 0.4),
			"bg_top": Color.html("111215"), "bg_bottom": Color.html("1D1E23"),
			"glow_a": Color(1.0, 1.0, 1.0, 0.0), "glow_b": Color(1.0, 1.0, 1.0, 0.0),
			"text": Color.html("ECECEE"), "muted": Color.html("9A9CA6"),
			"accent": Color.html("FFC857"), "lines": [Color.html("E9E9EC")],
		},
	}
