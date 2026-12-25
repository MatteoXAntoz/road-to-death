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
var _move_mode: String = "static"


func _ready() -> void:
	if not perspective_rig_path.is_empty():
		perspective_rig = get_node_or_null(perspective_rig_path) as PerspectiveRig
	if not markers_root_path.is_empty():
		markers_root = get_node_or_null(markers_root_path) as Node3D


func load_json_bank(res_path: String) -> void:
	if not FileAccess.file_exists(res_path):
		push_warning("CutscenePlayer: Missing %s" % res_path)
		return
	var fa := FileAccess.open(res_path, FileAccess.READ)
	var parsed: Variant = JSON.parse_string(fa.get_as_text())
	if typeof(parsed) == TYPE_DICTIONARY:
		_data = parsed


func play_cutscene(cutscene_id: String) -> void:
	var cs: Dictionary = _data.get(cutscene_id, {})
	if cs.is_empty():
		cutscene_finished.emit(cutscene_id, false)
		return
	_active_id = cutscene_id
	_beats = cs.get("beats", [])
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
	var beat: Dictionary = _beats[_beat_idx]
	_beat_dur = maxf(0.2, float(beat.get("dur", 3.0)))
	_beat_timer = 0.0

	# Audio cues
	for au in beat.get("audio", []):
		var s := String(au)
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
		EventBus.cutscene_world_action.emit(String(act), beat.get("action_params", {}))

	# Camera shot
	var shot: Dictionary = beat.get("shot", {})
	_move_mode = String(shot.get("move", "static"))
	_beat_fov = float(shot.get("fov", 62.0))
	var marker_name := String(shot.get("marker", ""))
	if markers_root and not marker_name.is_empty():
		var m := markers_root.get_node_or_null(marker_name) as Node3D
		if m:
			_from_marker = m.global_transform
			_to_marker = m.global_transform
			var end_name := String(shot.get("marker_end", ""))
			if not end_name.is_empty():
				var me := markers_root.get_node_or_null(end_name) as Node3D
				if me:
					_to_marker = me.global_transform
			if perspective_rig:
				perspective_rig.set_cutscene_camera(_from_marker, _beat_fov)


func _finish(skipped: bool) -> void:
	_playing = false
	var cs: Dictionary = _data.get(_active_id, {})
	if skipped:
		# Execute all remaining beat world actions so end-state is guaranteed exact!
		for i in range(max(0, _beat_idx), _beats.size()):
			for act in _beats[i].get("actions", []):
				EventBus.cutscene_world_action.emit(String(act), _beats[i].get("action_params", {}))
	var end_info: Dictionary = cs.get("on_end", {})
	var end_obj := String(end_info.get("objective", ""))
	if not end_obj.is_empty():
		EventBus.objective_updated.emit(end_obj, "", "activate_req")
	EventBus.cutscene_subtitle.emit("", "")
	EventBus.cutscene_skip_progress.emit(0.0)
	AudioManager.set_ducking(false)
	if perspective_rig:
		perspective_rig.set_cutscene_override(false)
	var end_state := String(end_info.get("state", "gameplay_ego"))
	if end_state == "gameplay_ego":
		GameState.change_to(GameState.State.GAMEPLAY_EGO, true)
	elif end_state == "gameplay_bird":
		GameState.change_to(GameState.State.GAMEPLAY_BIRD, true)
	var done_id := _active_id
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
	var t := clampf(_beat_timer / _beat_dur, 0.0, 1.0)
	if perspective_rig and _move_mode == "pan":
		perspective_rig.set_cutscene_camera(_from_marker.interpolate_with(_to_marker, t * t * (3.0 - 2.0 * t)), _beat_fov)
	if _beat_timer >= _beat_dur:
		_advance_beat()
