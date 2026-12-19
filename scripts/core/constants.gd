extends RefCounted
## Project-wide constants.
## Usage: const C = preload("res://scripts/core/constants.gd")

const APP_NAME: String = "ARROW MASTERS"
const DESIGN_WIDTH: int = 1080
const DESIGN_HEIGHT: int = 1920

## false = every level can be opened from the level list. Set true to unlock in order.
const LEVEL_LOCKING: bool = false

const DEFAULT_LANGUAGE: String = "en"
const SUPPORTED_LANGUAGES: Array[String] = ["en", "bn"]

# Save-file section names
const SECTION_PROFILE: String = "profile"
const SECTION_PROGRESS: String = "progress"
const SECTION_SETTINGS: String = "settings"
const SECTION_STATS: String = "stats"

# Audio bus names
const BUS_MASTER: String = "Master"
const BUS_MUSIC: String = "Music"
const BUS_SFX: String = "SFX"
