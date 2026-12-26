class_name CutscenePlayer
extends Node
## Data-driven Cutscene Player (Production Script 15.2).

signal cutscene_finished(cutscene_id: String, skipped: bool)

@export var perspective_rig_path: NodePath
@export var markers_root_path: NodePath

var perspective_rig: PerspectiveRig
var markers_root: Node3D

var _data: Dictionary = {}
var _active_id: String = ""
var _beats: Array = []
var _beat_idx: int = -1
var _beat_timer: float = 0.0
var _playing: bool = false
var _skippable: bool = true
var _skip_hold: float = 0.0
var _from_marker: Transform3D
var _to_marker: Transform3D
var _beat_dur: float = 1.0
var _beat_fov: float = 60.0
var _beat_fov_end: float = 60.0
var _move_mode: String = "static"
var _look_at_target: Node3D = null
var _has_shot_camera: bool = false


func _ready() -> void:
	if not perspective_rig_path.is_empty():
		perspective_rig = get_node_or_null(perspective_rig_path) as PerspectiveRig
	if not markers_root_path.is_empty():
		markers_root = get_node_or_null(markers_root_path) as Node3D


func load_json_bank(res_path: String) -> void:
	if not FileAccess.file_exists(res_path):
		push_warning("CutscenePlayer: Missing %s" % res_path)
		return
	var fa: FileAccess = FileAccess.open(res_path, FileAccess.READ)
	var parsed: Variant = JSON.parse_string(fa.get_as_text())
	if typeof(parsed) == TYPE_DICTIONARY:
		_data = parsed as Dictionary


func play_cutscene(cutscene_id: String) -> void:
	var cs_val: Variant = _data.get(cutscene_id, {})
	var cs: Dictionary = cs_val as Dictionary if typeof(cs_val) == TYPE_DICTIONARY else {}
	if cs.is_empty():
		cutscene_finished.emit(cutscene_id, false)
		return
	_active_id = cutscene_id
	_beats = cs.get("beats", []) as Array
	_skippable = bool(cs.get("skippable", true))
	_beat_idx = -1
	_skip_hold = 0.0
	_playing = true
	GameState.change_to(GameState.State.CUTSCENE)
	AudioManager.set_ducking(true)
	EventBus.cutscene_started.emit(_active_id, _skippable)
	_advance_beat()


func stop_and_skip() -> void:
	if not _playing:
		return
	_finish(true)


func _advance_beat() -> void:
	_beat_idx += 1
	if _beat_idx >= _beats.size():
		_finish(false)
		return
	var beat: Dictionary = _beats[_beat_idx] as Dictionary
	_beat_dur = maxf(0.2, float(beat.get("dur", 3.0)))
	_beat_timer = 0.0
	_look_at_target = null
	_has_shot_camera = false

	# Audio cues
	for au in beat.get("audio", []):
		var s: String = String(au)
		if s.begins_with("mus_"):
			AudioManager.play_music(s, 0.9, not s.contains("stinger"))
		elif s.begins_with("amb_"):
			AudioManager.set_ambience(s, true, -3.0)
		elif s.begins_with("sfx_"):
			AudioManager.play_sfx(s, 0.0)

	# Subtitle / dialog
	var dlg: Variant = beat.get("dialog", null)
	if typeof(dlg) == TYPE_DICTIONARY:
		var dd: Dictionary = dlg
		EventBus.cutscene_subtitle.emit(String(dd.get("speaker", "")), String(dd.get("key", "")))
	else:
		EventBus.cutscene_subtitle.emit("", "")

	# World actions
	for act in beat.get("actions", []):
		EventBus.cutscene_world_action.emit(String(act), beat.get("action_params", {}) as Dictionary)

	# Camera shot
	var shot_val: Variant = beat.get("shot", {})
	var shot: Dictionary = shot_val as Dictionary if typeof(shot_val) == TYPE_DICTIONARY else {}
	_move_mode = String(shot.get("move", "static"))
	_beat_fov = float(shot.get("fov", 62.0))
	_beat_fov_end = float(shot.get("fov_end", _beat_fov))
	var target_spec: String = String(shot.get("look_at_target", ""))
	if not target_spec.is_empty():
		_look_at_target = _resolve_look_at_target(target_spec)
	var marker_name: String = String(shot.get("marker", ""))
	if markers_root and not marker_name.is_empty():
		var m: Node3D = markers_root.get_node_or_null(marker_name) as Node3D
		if is_instance_valid(m):
			_from_marker = m.global_transform
			_to_marker = m.global_transform
			_has_shot_camera = true
			var end_name: String = String(shot.get("marker_end", ""))
			if not end_name.is_empty():
				var me: Node3D = markers_root.get_node_or_null(end_name) as Node3D
				if is_instance_valid(me):
					_to_marker = me.global_transform
			if perspective_rig:
				perspective_rig.set_cutscene_camera(_apply_look_at(_from_marker), _beat_fov)


func _resolve_look_at_target(target_spec: String) -> Node3D:
	if target_spec.is_empty():
		return null
	var direct: Node = get_node_or_null(NodePath(target_spec))
	if direct is Node3D:
		return direct as Node3D
	var level_root: Node = get_parent()
	if level_root:
		var from_root: Node = level_root.get_node_or_null(NodePath(target_spec))
		if from_root is Node3D:
			return from_root as Node3D
		for container_name in ["TrainRig", "TunnelWorld"]:
			var container: Node = level_root.get_node_or_null(container_name)
			if container:
				var sub: Node = container.get_node_or_null(NodePath(target_spec))
				if sub is Node3D:
					return sub as Node3D
				var found: Node = container.find_child(target_spec, true, false)
				if found is Node3D:
					return found as Node3D
		var any_found: Node = level_root.find_child(target_spec, true, false)
		if any_found is Node3D:
			return any_found as Node3D
	return null


func _apply_look_at(xform: Transform3D) -> Transform3D:
	if not is_instance_valid(_look_at_target):
		return xform
	var dir: Vector3 = _look_at_target.global_position - xform.origin
	if dir.length_squared() <= 0.0001:
		return xform
	var up_vec: Vector3 = Vector3.UP if absf(dir.normalized().dot(Vector3.UP)) < 0.99 else Vector3.FORWARD
	return Transform3D(Basis.looking_at(dir, up_vec), xform.origin)


func _finish(skipped: bool) -> void:
	_playing = false
	_look_at_target = null
	_has_shot_camera = false
	var cs_val: Variant = _data.get(_active_id, {})
	var cs: Dictionary = cs_val as Dictionary if typeof(cs_val) == TYPE_DICTIONARY else {}
	if skipped:
		# Execute all remaining beat world actions (never re-execute current beat _beat_idx).
		for i in range(maxi(0, _beat_idx + 1), _beats.size()):
			var rem_beat: Dictionary = _beats[i] as Dictionary
			for act in rem_beat.get("actions", []):
				EventBus.cutscene_world_action.emit(String(act), rem_beat.get("action_params", {}) as Dictionary)
	var end_info: Dictionary = cs.get("on_end", {}) as Dictionary
	var end_obj: String = String(end_info.get("objective", ""))
	if not end_obj.is_empty():
		EventBus.objective_updated.emit(end_obj, "", "activate_req")
	EventBus.cutscene_subtitle.emit("", "")
	EventBus.cutscene_skip_progress.emit(0.0)
	AudioManager.set_ducking(false)
	if perspective_rig:
		perspective_rig.set_cutscene_override(false)
	var end_state: String = String(end_info.get("state", "gameplay_ego"))
	if end_state == "gameplay_ego":
		GameState.change_to(GameState.State.GAMEPLAY_EGO, true)
	elif end_state == "gameplay_bird":
		GameState.change_to(GameState.State.GAMEPLAY_BIRD, true)
	var done_id: String = _active_id
	EventBus.cutscene_ended.emit(done_id, skipped)
	cutscene_finished.emit(done_id, skipped)


func _process(delta: float) -> void:
	if not _playing:
		return
	if GameState.current_state == GameState.State.PAUSE:
		return

	if _skippable and Input.is_action_pressed("skip_cutscene"):
		_skip_hold += delta * 1.15
		EventBus.cutscene_skip_progress.emit(clampf(_skip_hold, 0.0, 1.0))
		if _skip_hold >= 1.0:
			stop_and_skip()
			return
	else:
		_skip_hold = maxf(0.0, _skip_hold - delta * 2.5)
		EventBus.cutscene_skip_progress.emit(_skip_hold)

	_beat_timer += delta
	var t: float = clampf(_beat_timer / _beat_dur, 0.0, 1.0)
	var eased: float = t * t * (3.0 - 2.0 * t)
	if perspective_rig and _has_shot_camera:
		var has_fov_interp: bool = not is_equal_approx(_beat_fov, _beat_fov_end)
		var has_look_at: bool = is_instance_valid(_look_at_target)
		if _move_mode == "pan" or has_fov_interp or has_look_at:
			var base_xform: Transform3D = _from_marker.interpolate_with(_to_marker, eased) if _move_mode == "pan" else _from_marker
			var cur_fov: float = lerpf(_beat_fov, _beat_fov_end, eased)
			perspective_rig.set_cutscene_camera(_apply_look_at(base_xform), cur_fov)
	if _beat_timer >= _beat_dur:
		_advance_beat()
