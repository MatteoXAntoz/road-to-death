extends Node
## SYS-003 Save/Load & SYS-023 Checkpoints with version checking and safe error reporting.

const SAVE_DIR := "user://saves/"
const SAVE_VERSION := 1
const SLOTS := ["autosave", "slot_1", "slot_2", "slot_3"]

var last_loaded_data: Dictionary = {}


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	DirAccess.make_dir_recursive_absolute(SAVE_DIR)


func _slot_path(slot_id: String) -> String:
	return SAVE_DIR + slot_id + ".json"


func has_any_save() -> bool:
	for s in SLOTS:
		if FileAccess.file_exists(_slot_path(s)):
			return true
	return false


func get_latest_slot() -> String:
	var best_slot := ""
	var best_time := -1
	for s in SLOTS:
		var info := get_slot_meta(s)
		if info.is_empty():
			continue
		var ts := int(info.get("unix_time", 0))
		if ts > best_time:
			best_time = ts
			best_slot = s
	return best_slot


func get_slot_meta(slot_id: String) -> Dictionary:
	var p := _slot_path(slot_id)
	if not FileAccess.file_exists(p):
		return {}
	var fa := FileAccess.open(p, FileAccess.READ)
	if fa == null:
		return {}
	var parsed: Variant = JSON.parse_string(fa.get_as_text())
	if typeof(parsed) != TYPE_DICTIONARY:
		return {"corrupt": true, "slot_id": slot_id}
	var d: Dictionary = parsed
	if int(d.get("version", -1)) != SAVE_VERSION:
		return {"corrupt": true, "slot_id": slot_id}
	return {
		"slot_id": slot_id,
		"level_id": d.get("level_id", "level_01"),
		"checkpoint": d.get("checkpoint", "SCN-L01-001"),
		"date": d.get("date", ""),
		"play_time_sec": d.get("play_time_sec", 0.0),
		"unix_time": d.get("unix_time", 0),
		"corrupt": false,
	}


func save_game(slot_id: String, extra: Dictionary = {}) -> bool:
	DirAccess.make_dir_recursive_absolute(SAVE_DIR)
	var payload: Dictionary = {
		"version": SAVE_VERSION,
		"slot_id": slot_id,
		"level_id": GameState.current_level_id if not GameState.current_level_id.is_empty() else "level_01",
		"checkpoint": GameState.current_checkpoint,
		"difficulty": GameState.difficulty,
		"unlocked_levels": GameState.unlocked_levels,
		"completed_levels": GameState.completed_levels,
		"decisions": GameState.decisions,
		"trust": GameState.trust,
		"play_time_sec": GameState.play_time_sec,
		"attacks_fended": GameState.attacks_fended,
		"attempts": GameState.attempts,
		"date": Time.get_datetime_string_from_system(false, true),
		"unix_time": int(Time.get_unix_time_from_system()),
		"level_state": extra,
	}
	var fa := FileAccess.open(_slot_path(slot_id), FileAccess.WRITE)
	if fa == null:
		EventBus.save_completed.emit(slot_id, false)
		return false
	fa.store_string(JSON.stringify(payload, "\t"))
	EventBus.save_completed.emit(slot_id, true)
	AudioManager.play_ui("ui_save")
	return true


func load_game(slot_id: String) -> Dictionary:
	var p := _slot_path(slot_id)
	if not FileAccess.file_exists(p):
		EventBus.error_popup_requested.emit("err_save_corrupt", slot_id)
		return {}
	var fa := FileAccess.open(p, FileAccess.READ)
	if fa == null:
		EventBus.error_popup_requested.emit("err_save_corrupt", slot_id)
		return {}
	var parsed: Variant = JSON.parse_string(fa.get_as_text())
	if typeof(parsed) != TYPE_DICTIONARY:
		EventBus.error_popup_requested.emit("err_save_corrupt", "JSON parse error")
		return {}
	var d: Dictionary = parsed
	if int(d.get("version", -1)) != SAVE_VERSION:
		EventBus.error_popup_requested.emit("err_save_corrupt", "Version mismatch")
		return {}
	GameState.current_level_id = String(d.get("level_id", "level_01"))
	GameState.current_checkpoint = String(d.get("checkpoint", "SCN-L01-001"))
	GameState.difficulty = String(d.get("difficulty", "normal"))
	GameState.decisions = d.get("decisions", {})
	GameState.trust = d.get("trust", {"lena": 50, "elias": 40})
	GameState.play_time_sec = float(d.get("play_time_sec", 0.0))
	GameState.attacks_fended = int(d.get("attacks_fended", 0))
	GameState.attempts = int(d.get("attempts", 1))
	var ul: Array = d.get("unlocked_levels", ["level_01"])
	GameState.unlocked_levels.clear()
	for x in ul:
		GameState.unlocked_levels.append(String(x))
	var cl: Array = d.get("completed_levels", [])
	GameState.completed_levels.clear()
	for x in cl:
		GameState.completed_levels.append(String(x))
	last_loaded_data = d
	return d


func delete_slot(slot_id: String) -> void:
	var p := _slot_path(slot_id)
	if FileAccess.file_exists(p):
		DirAccess.remove_absolute(p)
