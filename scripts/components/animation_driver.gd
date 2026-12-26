class_name AnimationDriver
extends Node
## Lightweight procedural animation driver for smooth articulated cartoon rigs without requiring separate baked clips.

@export var model_root_path: NodePath

var _model: Node3D = null
var _head: Node3D = null
var _torso: Node3D = null
var _arm_l: Node3D = null
var _arm_r: Node3D = null
var _leg_l: Node3D = null
var _leg_r: Node3D = null
var _bob_phase: float = 0.0
var _pound_phase: float = 0.0
var _base_y: float = 0.0
var _rig_resolved: bool = false


func _ready() -> void:
	_resolve_rig()


func _resolve_rig() -> void:
	if _rig_resolved and is_instance_valid(_model):
		return
	if not model_root_path.is_empty():
		_model = get_node_or_null(model_root_path) as Node3D
	if _model == null and get_parent() is Node3D:
		for c: Node in get_parent().get_children():
			if c is Node3D and c.name.begins_with("Model"):
				_model = c as Node3D
				break
	if _model != null:
		_base_y = _model.position.y
		_head = _model.find_child("Head", true, false) as Node3D
		_torso = _model.find_child("Torso", true, false) as Node3D
		_arm_l = _model.find_child("ArmL", true, false) as Node3D
		_arm_r = _model.find_child("ArmR", true, false) as Node3D
		_leg_l = _model.find_child("LegL", true, false) as Node3D
		_leg_r = _model.find_child("LegR", true, false) as Node3D
		_rig_resolved = true


func update_locomotion(delta: float, speed: float, is_zombie: bool = false, is_staggered: bool = false) -> void:
	if _model == null:
		_resolve_rig()
	if not is_instance_valid(_model):
		return

	if is_staggered:
		_bob_phase += delta * 12.0
		var wobble: float = sin(_bob_phase)
		_model.position.y = lerpf(_model.position.y, _base_y, delta * 10.0)
		_model.rotation.x = lerpf(_model.rotation.x, 0.12, delta * 12.0)
		_model.rotation.z = lerpf(_model.rotation.z, wobble * 0.12, delta * 12.0)
		_lerp_rot(_torso, Vector3(0.34, 0.0, wobble * 0.14), delta * 12.0)
		_lerp_rot(_head, Vector3(0.30, 0.0, -wobble * 0.16), delta * 12.0)
		_lerp_rot(_arm_l, Vector3(0.45, 0.0, -0.35), delta * 12.0)
		_lerp_rot(_arm_r, Vector3(0.30, 0.0, 0.35), delta * 12.0)
		_lerp_rot(_leg_l, Vector3(-0.22, 0.0, 0.0), delta * 12.0)
		_lerp_rot(_leg_r, Vector3(0.18, 0.0, 0.0), delta * 12.0)
		return

	if speed > 0.15:
		var is_running: bool = (not is_zombie) and speed > 3.6
		var base_freq: float = 8.2 if is_zombie else (11.8 if is_running else 9.2)
		var freq: float = base_freq * clampf(speed / 3.0, 0.55, 1.75)
		_bob_phase += delta * freq
		var swing: float = sin(_bob_phase)
		var stride: float = clampf(speed / 3.2, 0.4, 1.2)

		_model.position.y = _base_y + absf(swing) * (0.055 if is_zombie else (0.065 if is_running else 0.04))
		_model.rotation.z = lerpf(_model.rotation.z, swing * (0.075 if is_zombie else 0.025), delta * 10.0)
		_model.rotation.x = lerpf(_model.rotation.x, 0.0, delta * 8.0)

		var leg_amp: float = (0.48 if is_zombie else (0.72 if is_running else 0.52)) * stride
		_lerp_rot_x(_leg_l, swing * leg_amp, delta * 14.0)
		_lerp_rot_x(_leg_r, -swing * leg_amp, delta * 14.0)

		if is_zombie:
			var reach_sway: float = sin(_bob_phase * 0.9) * 0.22
			var reach_alt: float = sin(_bob_phase * 0.9 + 0.7) * 0.22
			_lerp_rot(_arm_l, Vector3(0.62 + reach_sway, 0.0, 0.08), delta * 10.0)
			_lerp_rot(_arm_r, Vector3(0.54 - reach_alt, 0.0, -0.08), delta * 10.0)
			_lerp_rot(_torso, Vector3(-0.18 + absf(swing) * 0.05, 0.0, swing * 0.09), delta * 8.0)
			_lerp_rot(_head, Vector3(-0.08 + cos(_bob_phase) * 0.06, 0.0, -swing * 0.12), delta * 8.0)
		else:
			var arm_amp: float = (0.68 if is_running else 0.42) * stride
			_lerp_rot(_arm_l, Vector3(-swing * arm_amp, 0.0, 0.04), delta * 14.0)
			_lerp_rot(_arm_r, Vector3(swing * arm_amp, 0.0, -0.04), delta * 14.0)
			_lerp_rot(_torso, Vector3(-0.12 if is_running else -0.04, 0.0, swing * 0.03), delta * 8.0)
			_lerp_rot(_head, Vector3(0.04 if is_running else 0.0, 0.0, 0.0), delta * 8.0)
		return

	_bob_phase += delta * 1.8
	var breath: float = sin(_bob_phase)
	_model.position.y = _base_y + breath * 0.012
	_model.rotation.z = lerpf(_model.rotation.z, 0.0, delta * 6.0)
	_model.rotation.x = lerpf(_model.rotation.x, 0.0, delta * 6.0)
	_lerp_rot_x(_leg_l, 0.0, delta * 8.0)
	_lerp_rot_x(_leg_r, 0.0, delta * 8.0)

	if is_zombie:
		_lerp_rot(_torso, Vector3(-0.14 + breath * 0.03, 0.0, breath * 0.04), delta * 5.0)
		_lerp_rot(_head, Vector3(-0.05 + breath * 0.04, 0.0, 0.10 * cos(_bob_phase * 0.7)), delta * 5.0)
		_lerp_rot(_arm_l, Vector3(0.32 + breath * 0.06, 0.0, 0.06), delta * 6.0)
		_lerp_rot(_arm_r, Vector3(0.26 - breath * 0.06, 0.0, -0.06), delta * 6.0)
	else:
		_lerp_rot(_torso, Vector3(breath * 0.015, 0.0, 0.0), delta * 6.0)
		_lerp_rot(_head, Vector3.ZERO, delta * 6.0)
		_lerp_rot(_arm_l, Vector3(breath * 0.03, 0.0, 0.02), delta * 6.0)
		_lerp_rot(_arm_r, Vector3(-breath * 0.03, 0.0, -0.02), delta * 6.0)


func play_pound_door(delta: float) -> void:
	if _model == null:
		_resolve_rig()
	if not is_instance_valid(_model):
		return

	_pound_phase += delta * 9.0
	var slam: float = sin(_pound_phase)
	var slam_alt: float = sin(_pound_phase + 0.85)
	_model.position.y = _base_y + absf(slam) * 0.035
	_model.rotation.x = lerpf(_model.rotation.x, -0.06, delta * 10.0)
	_model.rotation.z = lerpf(_model.rotation.z, slam * 0.05, delta * 10.0)
	_lerp_rot(_torso, Vector3(-0.20 + maxf(0.0, slam) * 0.14, 0.0, slam * 0.08), delta * 14.0)
	_lerp_rot(_head, Vector3(-0.10 + slam * 0.12, 0.0, -slam * 0.10), delta * 12.0)
	_lerp_rot(_arm_l, Vector3(0.78 + slam * 0.48, 0.0, 0.10), delta * 18.0)
	_lerp_rot(_arm_r, Vector3(0.78 + slam_alt * 0.48, 0.0, -0.10), delta * 18.0)
	_lerp_rot_x(_leg_l, 0.18, delta * 10.0)
	_lerp_rot_x(_leg_r, -0.22, delta * 10.0)


func _lerp_rot(part: Node3D, target_rot: Vector3, weight: float) -> void:
	if not is_instance_valid(part):
		return
	var t: float = clampf(weight, 0.0, 1.0)
	part.rotation.x = lerpf(part.rotation.x, target_rot.x, t)
	part.rotation.y = lerpf(part.rotation.y, target_rot.y, t)
	part.rotation.z = lerpf(part.rotation.z, target_rot.z, t)


func _lerp_rot_x(part: Node3D, target_x: float, weight: float) -> void:
	if not is_instance_valid(part):
		return
	part.rotation.x = lerpf(part.rotation.x, target_x, clampf(weight, 0.0, 1.0))
