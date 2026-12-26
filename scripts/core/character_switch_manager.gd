class_name CharacterSwitchManager
extends Node
## SYS-005 Character Switch manager (Marek playable in L1; Lena/Elias unlock later per script).

@export var perspective_rig: PerspectiveRig

var roster: Array[CharacterController] = []
var active_index: int = 0


func register_character(ch: CharacterController) -> void:
	if not (ch in roster):
		roster.append(ch)
	_emit_roster()


func refresh_roster() -> void:
	_emit_roster()


func get_active() -> CharacterController:
	if roster.is_empty():
		return null
	return roster[clampi(active_index, 0, roster.size() - 1)]


func switch_to_index(idx: int) -> bool:
	if idx < 0 or idx >= roster.size():
		return false
	var target := roster[idx]
	if target.char_data and not target.char_data.playable_in_l1 and GameState.current_level_id == "level_01":
		AudioManager.play_ui("ui_error")
		EventBus.world_action_hint.emit(tr("char_locked_l1"))
		return false
	for i in range(roster.size()):
		roster[i].is_player_controlled = (i == idx)
	active_index = idx
	if perspective_rig:
		perspective_rig.set_active_character(target)
	AudioManager.play_ui("ui_switch_char")
	EventBus.character_switched.emit(target.char_data.id if target.char_data else target.name, target)
	_emit_roster()
	return true


func _emit_roster() -> void:
	var summary: Array = []
	for i in range(roster.size()):
		var c := roster[i]
		summary.append({
			"index": i,
			"id": c.char_data.id if c.char_data else c.name,
			"name_key": c.char_data.display_name_key if c.char_data else c.name,
			"role_key": c.char_data.role_key if c.char_data else "",
			"hp": c.health.current_health if c.health else 100.0,
			"max_hp": c.health.max_health if c.health else 100.0,
			"active": (i == active_index),
			"locked": (c.char_data != null and not c.char_data.playable_in_l1 and GameState.current_level_id == "level_01"),
		})
	EventBus.character_roster_changed.emit(summary)
