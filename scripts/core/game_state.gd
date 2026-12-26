extends Node
## SYS-001 Game State Machine (Production Script 15.3).

enum State {
	BOOT,
	MAIN_MENU,
	LOADING,
	CUTSCENE,
	GAMEPLAY_EGO,
	GAMEPLAY_BIRD,
	PAUSE,
	DIALOGUE,
	MAP,
	GAME_OVER,
	LEVEL_COMPLETE,
}

const ALLOWED_TRANSITIONS: Dictionary = {
	State.BOOT: [State.MAIN_MENU, State.LOADING, State.CUTSCENE, State.GAMEPLAY_EGO],
	State.MAIN_MENU: [State.LOADING, State.MAIN_MENU],
	State.LOADING: [State.CUTSCENE, State.GAMEPLAY_EGO, State.GAMEPLAY_BIRD, State.MAIN_MENU],
	State.CUTSCENE: [State.GAMEPLAY_EGO, State.GAMEPLAY_BIRD, State.PAUSE, State.DIALOGUE, State.LEVEL_COMPLETE, State.MAIN_MENU, State.GAME_OVER],
	State.GAMEPLAY_EGO: [State.GAMEPLAY_BIRD, State.CUTSCENE, State.PAUSE, State.DIALOGUE, State.MAP, State.GAME_OVER, State.LEVEL_COMPLETE, State.MAIN_MENU, State.LOADING],
	State.GAMEPLAY_BIRD: [State.GAMEPLAY_EGO, State.CUTSCENE, State.PAUSE, State.DIALOGUE, State.MAP, State.GAME_OVER, State.LEVEL_COMPLETE, State.MAIN_MENU, State.LOADING],
	State.PAUSE: [State.GAMEPLAY_EGO, State.GAMEPLAY_BIRD, State.CUTSCENE, State.MAIN_MENU, State.LOADING],
	State.DIALOGUE: [State.GAMEPLAY_EGO, State.GAMEPLAY_BIRD, State.CUTSCENE, State.PAUSE, State.GAME_OVER, State.LEVEL_COMPLETE],
	State.MAP: [State.GAMEPLAY_EGO, State.GAMEPLAY_BIRD, State.PAUSE],
	State.GAME_OVER: [State.LOADING, State.MAIN_MENU, State.GAMEPLAY_EGO],
	State.LEVEL_COMPLETE: [State.LOADING, State.MAIN_MENU],
}

var current_state: int = State.BOOT
var previous_state: int = State.BOOT
var current_level_id: String = ""
var current_checkpoint: String = "SCN-L01-001"
var difficulty: String = "normal"  # easy / normal / hard
var unlocked_levels: Array[String] = ["level_01"]
var completed_levels: Array[String] = []
var decisions: Dictionary = {}
var trust: Dictionary = {"lena": 50, "elias": 40}
var play_time_sec: float = 0.0
var attacks_fended: int = 0
var attempts: int = 1
var is_bird_eye: bool = false


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS


func _process(delta: float) -> void:
	if current_state in [State.GAMEPLAY_EGO, State.GAMEPLAY_BIRD, State.CUTSCENE, State.DIALOGUE]:
		play_time_sec += delta


func change_to(new_state: int, force: bool = false) -> bool:
	if new_state == current_state:
		return true
	var allowed: Array = ALLOWED_TRANSITIONS.get(current_state, [])
	if not force and not (new_state in allowed):
		push_warning("GameState: Invalid transition %s -> %s" % [State.keys()[current_state], State.keys()[new_state]])
		return false
	previous_state = current_state
	current_state = new_state
	if new_state == State.GAMEPLAY_EGO:
		is_bird_eye = false
	elif new_state == State.GAMEPLAY_BIRD:
		is_bird_eye = true

	var should_pause: bool = new_state in [State.PAUSE, State.MAP, State.GAME_OVER, State.LEVEL_COMPLETE]
	get_tree().paused = should_pause

	if new_state == State.GAMEPLAY_EGO:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	elif new_state in [State.MAIN_MENU, State.PAUSE, State.DIALOGUE, State.MAP, State.GAME_OVER, State.LEVEL_COMPLETE, State.GAMEPLAY_BIRD, State.CUTSCENE]:
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE

	EventBus.state_changed.emit(previous_state, current_state)
	return true


func is_gameplay_active() -> bool:
	return current_state in [State.GAMEPLAY_EGO, State.GAMEPLAY_BIRD]


func is_player_action_allowed() -> bool:
	return current_state in [State.GAMEPLAY_EGO, State.GAMEPLAY_BIRD]


func record_decision(decision_id: String, choice_id: String) -> void:
	decisions[decision_id] = choice_id
	EventBus.decision_made.emit(decision_id, choice_id)


func adjust_trust(char_id: String, delta_val: int) -> void:
	trust[char_id] = clampi(int(trust.get(char_id, 50)) + delta_val, 0, 100)


func reset_level_run(level_id: String) -> void:
	current_level_id = level_id
	current_checkpoint = "SCN-L01-001" if level_id == "level_01" else "START"
	attacks_fended = 0
	play_time_sec = 0.0


func mark_level_complete(level_id: String) -> void:
	if not (level_id in completed_levels):
		completed_levels.append(level_id)
	var idx := level_id.substr(level_id.length() - 2, 2).to_int()
	if idx >= 1 and idx < 12:
		var next_id := "level_%02d" % (idx + 1)
		if not (next_id in unlocked_levels):
			unlocked_levels.append(next_id)


func get_difficulty_mult(key: String) -> float:
	match difficulty:
		"easy":
			match key:
				"damage": return 0.65
				"barricade_hp": return 1.35
				"noise": return 0.85
		"hard":
			match key:
				"damage": return 1.45
				"barricade_hp": return 0.75
				"noise": return 1.25
	return 1.0
