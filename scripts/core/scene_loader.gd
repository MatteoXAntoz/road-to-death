extends Node
## SYS-002 Async Scene/Level Loader (Production Script 15.3).

const LEVEL_SCENES: Dictionary = {
	"level_01": "res://scenes/levels/level_01_zug_tunnel.tscn",
}

const STALL_TIMEOUT_SEC: float = 8.0

var _pending_path: String = ""
var _pending_level_id: String = ""
var _is_loading: bool = false
var _container: Node = null
var _current_level: Node = null
var _last_prog: float = -1.0
var _stall_timer: float = 0.0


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
	_last_prog = -1.0
	_stall_timer = 0.0
	var err: Error = ResourceLoader.load_threaded_request(scene_path)
	if err != OK:
		_load_sync_fallback(scene_path)
		return
	_is_loading = true


func unload_current_level() -> void:
	EventBus.level_unload_requested.emit()
	EventBus.objectives_cleared.emit()
	if is_instance_valid(_current_level):
		_current_level.queue_free()
		_current_level = null


func _process(delta: float) -> void:
	if not _is_loading:
		return
	var arr: Array = []
	var status: ResourceLoader.ThreadLoadStatus = ResourceLoader.load_threaded_get_status(_pending_path, arr)
	if status == ResourceLoader.THREAD_LOAD_IN_PROGRESS:
		var prog: float = float(arr[0]) if arr.size() > 0 else 0.5
		if is_equal_approx(prog, _last_prog):
			_stall_timer += delta
		else:
			_last_prog = prog
			_stall_timer = 0.0
		EventBus.loading_progress.emit(clampf(prog, 0.05, 0.95), "loading_default_goal")
		if _stall_timer >= STALL_TIMEOUT_SEC:
			_is_loading = false
			_load_sync_fallback(_pending_path)
	elif status == ResourceLoader.THREAD_LOAD_LOADED:
		_is_loading = false
		var packed: PackedScene = ResourceLoader.load_threaded_get(_pending_path) as PackedScene
		if packed == null:
			_load_sync_fallback(_pending_path)
			return
		_finish_load(packed, _pending_path)
	else:
		_is_loading = false
		_load_sync_fallback(_pending_path)


func _load_sync_fallback(scene_path: String) -> void:
	push_warning("SceneLoader: Threaded load failed or stalled for %s, falling back to ResourceLoader.load()" % scene_path)
	var packed: PackedScene = ResourceLoader.load(scene_path) as PackedScene
	_finish_load(packed, scene_path)


func _finish_load(packed: PackedScene, scene_path: String) -> void:
	_is_loading = false
	_stall_timer = 0.0
	if packed == null:
		EventBus.error_popup_requested.emit("err_load_failed", scene_path)
		GameState.change_to(GameState.State.MAIN_MENU, true)
		return
	EventBus.loading_progress.emit(1.0, "loading_default_goal")
	if _container == null:
		var tree: SceneTree = get_tree()
		if tree != null and tree.change_scene_to_packed(packed) == OK:
			EventBus.level_loaded.emit(_pending_level_id)
			return
		EventBus.error_popup_requested.emit("err_load_failed", scene_path)
		GameState.change_to(GameState.State.MAIN_MENU, true)
		return
	var inst: Node = packed.instantiate()
	if inst == null:
		EventBus.error_popup_requested.emit("err_load_failed", scene_path)
		GameState.change_to(GameState.State.MAIN_MENU, true)
		return
	_container.add_child(inst)
	_current_level = inst
	EventBus.level_loaded.emit(_pending_level_id)
