class_name DoorController
extends Node3D
## Smooth tweened door hinge controller with open/close animation and locked rattle feedback.

signal door_state_changed(is_open: bool)

@export var hinge_path: NodePath = NodePath("Hinge")
@export var is_open: bool = false

var _hinge: Node3D = null
var _open_tween: Tween = null
var _rattle_tween: Tween = null
var _rattle_active: bool = false
var _rattle_base_y: float = 0.0


func _ready() -> void:
	_hinge = _resolve_hinge()


func set_open(open_flag: bool, target_angle_deg: float = 82.0, duration: float = 0.45) -> void:
	is_open = open_flag
	var hinge: Node3D = _resolve_hinge()
	if hinge == null:
		return
	_kill_tweens()
	_rattle_active = false
	var target_rad: float = deg_to_rad(target_angle_deg) if open_flag else 0.0
	if duration <= 0.0 or not is_inside_tree():
		hinge.rotation.y = target_rad
		door_state_changed.emit(is_open)
		return
	_open_tween = create_tween()
	_open_tween.set_trans(Tween.TRANS_CUBIC)
	_open_tween.set_ease(Tween.EASE_OUT if open_flag else Tween.EASE_IN_OUT)
	_open_tween.tween_property(hinge, "rotation:y", target_rad, duration)
	_open_tween.finished.connect(_on_open_tween_finished)


func play_rattle() -> void:
	var hinge: Node3D = _resolve_hinge()
	if hinge == null or not is_inside_tree():
		return
	if _open_tween != null and _open_tween.is_valid() and _open_tween.is_running():
		return
	if _rattle_tween != null and _rattle_tween.is_valid():
		_rattle_tween.kill()
	if not _rattle_active:
		_rattle_base_y = hinge.rotation.y
	else:
		hinge.rotation.y = _rattle_base_y
	_rattle_active = true
	var amp: float = deg_to_rad(2.8)
	_rattle_tween = create_tween()
	_rattle_tween.set_trans(Tween.TRANS_SINE)
	_rattle_tween.set_ease(Tween.EASE_IN_OUT)
	_rattle_tween.tween_property(hinge, "rotation:y", _rattle_base_y + amp, 0.055)
	_rattle_tween.tween_property(hinge, "rotation:y", _rattle_base_y - amp * 0.85, 0.065)
	_rattle_tween.tween_property(hinge, "rotation:y", _rattle_base_y + amp * 0.55, 0.055)
	_rattle_tween.tween_property(hinge, "rotation:y", _rattle_base_y - amp * 0.3, 0.05)
	_rattle_tween.tween_property(hinge, "rotation:y", _rattle_base_y, 0.055)
	_rattle_tween.finished.connect(_on_rattle_tween_finished)


func _resolve_hinge() -> Node3D:
	if _hinge != null and is_instance_valid(_hinge):
		return _hinge
	if not hinge_path.is_empty():
		_hinge = get_node_or_null(hinge_path) as Node3D
	if _hinge == null:
		_hinge = get_node_or_null("Hinge") as Node3D
	return _hinge


func _kill_tweens() -> void:
	if _open_tween != null and _open_tween.is_valid():
		_open_tween.kill()
	if _rattle_tween != null and _rattle_tween.is_valid():
		_rattle_tween.kill()


func _on_open_tween_finished() -> void:
	door_state_changed.emit(is_open)


func _on_rattle_tween_finished() -> void:
	_rattle_active = false
