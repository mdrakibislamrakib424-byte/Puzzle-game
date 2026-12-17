extends Node
## Global event bus (autoload "EventBus").
## Decouples systems: emitters and listeners never reference each other.
## Rules: past-tense signal names, typed parameters, no logic in this file.

# --- Game flow ---
@warning_ignore("unused_signal")
signal game_state_changed(previous: int, current: int)

# --- Save system ---
@warning_ignore("unused_signal")
signal save_loaded
@warning_ignore("unused_signal")
signal save_completed(success: bool)

# --- Settings ---
@warning_ignore("unused_signal")
signal settings_changed(key: String, value: Variant)
