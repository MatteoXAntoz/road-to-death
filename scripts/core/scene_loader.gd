extends Node
## SYS-002 Async Scene/Level Loader (Production Script 15.3).

const LEVEL_SCENES: Dictionary = {
	"level_01": "res://scenes/levels/level_01_zug_tunnel.tscn",
}

var _pending_path: String = ""
var _pending_level_id: String = ""
var _is_loading: bool = false
var _container: Node = null
var _current_level: Node = null


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS


func set_level_container(node: Node) -> void:
	_container = node


func load_level(level_id: String) -> void:
	var scene_path: String = LEVEL_SCENES.get(level_id, "")
	if scene_path.is_empty() or not ResourceLoader.exists(scene_path):
		EventBus.error_popup_requested.emit("err_load_failed", level_id)
		GameState.change_to(GameState.State.MAIN_MENU, true)
		return
	unload_current_level()
	GameState.current_level_id = level_id
	GameState.change_to(GameState.State.LOADING, true)
	EventBus.loading_progress.emit(0.05, "loading_default_goal")
	_pending_path = scene_path
	_pending_level_id = level_id
	var err := ResourceLoader.load_threaded_request(scene_path)
	if err != OK:
		EventBus.error_popup_requested.emit("err_load_failed", scene_path)
		GameState.change_to(GameState.State.MAIN_MENU, true)
		return
	_is_loading = true


func unload_current_level() -> void:
	EventBus.level_unload_requested.emit()
	EventBus.objectives_cleared.emit()
	if is_instance_valid(_current_level):
		_current_level.queue_free()
		_current_level = null


func _process(_delta: float) -> void:
	if not _is_loading:
		return
	var arr := []
	var status := ResourceLoader.load_threaded_get_status(_pending_path, arr)
	if status == ResourceLoader.THREAD_LOAD_IN_PROGRESS:
		var prog := float(arr[0]) if arr.size() > 0 else 0.5
		EventBus.loading_progress.emit(clampf(prog, 0.05, 0.95), "loading_default_goal")
	elif status == ResourceLoader.THREAD_LOAD_LOADED:
		_is_loading = false
		EventBus.loading_progress.emit(1.0, "loading_default_goal")
		var packed := ResourceLoader.load_threaded_get(_pending_path) as PackedScene
		if packed == null or _container == null:
			EventBus.error_popup_requested.emit("err_load_failed", _pending_path)
			GameState.change_to(GameState.State.MAIN_MENU, true)
			return
		var inst := packed.instantiate()
		_container.add_child(inst)
		_current_level = inst
		EventBus.level_loaded.emit(_pending_level_id)
	else:
		_is_loading = false
		EventBus.error_popup_requested.emit("err_load_failed", _pending_path)
		GameState.change_to(GameState.State.MAIN_MENU, true)
