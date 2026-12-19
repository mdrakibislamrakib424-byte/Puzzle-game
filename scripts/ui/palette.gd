extends RefCounted
## ARROW MASTERS design system: every colour used by the UI lives here.
## Usage: const Palette = preload("res://scripts/ui/palette.gd")

const BG_TOP: Color = Color(0.055, 0.067, 0.149)  # screen gradient top
const BG_BOTTOM: Color = Color(0.114, 0.137, 0.322)  # screen gradient bottom
const BG_DARK: Color = Color(0.071, 0.082, 0.180)
const GLOW_A: Color = Color(0.357, 0.424, 1.000, 0.07)
const GLOW_B: Color = Color(1.000, 0.420, 0.541, 0.05)
const PANEL: Color = Color(0.102, 0.122, 0.259)
const PANEL_LIGHT: Color = Color(0.165, 0.192, 0.439)
const BOARD_FILL: Color = Color(0.090, 0.106, 0.231)
const BOARD_BORDER: Color = Color(0.196, 0.231, 0.502)
const BOARD_SHADOW: Color = Color(0.000, 0.000, 0.000, 0.35)
const CELL: Color = Color(0.133, 0.157, 0.314)
const ACCENT: Color = Color(1.000, 0.784, 0.341)  # gold: primary buttons, stars
const DANGER: Color = Color(1.000, 0.302, 0.427)  # blocked / lives
const HEART: Color = Color(1.000, 0.361, 0.478)
const TEXT: Color = Color(0.918, 0.941, 1.000)
const TEXT_MUTED: Color = Color(0.561, 0.627, 0.839)
const OVERLAY_DIM: Color = Color(0.027, 0.039, 0.102, 0.78)

## Arrow tile colours (cycled by cell position so neighbours differ).
const ARROW_COLORS: Array = [
	Color(1.000, 0.420, 0.541),
	Color(1.000, 0.710, 0.278),
	Color(0.247, 0.824, 0.753),
	Color(0.435, 0.608, 1.000),
	Color(0.702, 0.533, 1.000),
	Color(0.345, 0.902, 0.627),
]

## Special-arrow and obstacle colours (Phase 01 Part 2)
const WALL: Color = Color(0.231, 0.263, 0.471)
const WALL_TOP: Color = Color(0.333, 0.376, 0.651)
const ICE: Color = Color(0.749, 0.914, 1.000, 0.50)
const ICE_EDGE: Color = Color(0.902, 0.965, 1.000, 0.90)
const EXPLOSIVE: Color = Color(1.000, 0.478, 0.271)
const SPECIAL: Color = Color(1.000, 0.784, 0.341)
const BADGE: Color = Color(0.071, 0.082, 0.180, 0.92)
const SELECT: Color = Color(1.000, 0.784, 0.341)

## Maze look
const DOT: Color = Color(0.560, 0.630, 0.840, 0.20)
const PANEL_DARK: Color = Color(0.090, 0.105, 0.230)
const LOCK_GREY: Color = Color(0.45, 0.50, 0.70)
