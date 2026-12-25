class_name AnimationDriver
extends Node
## Lightweight procedural animation driver for smooth cartoon rigs without requiring separate baked clips.

@export var model_root_path: NodePath
var _model: Node3D
var _bob_phase: float = 0.0
var _base_y: float = 0.0


func _ready() -> void:
	if not model_root_path.is_empty():
		_model = get_node_or_null(model_root_path) as Node3D
	if _model == null and get_parent() is Node3D:
		for c in get_parent().get_children():
			if c is Node3D and c.name.begins_with("Model"):
				_model = c as Node3D
				break
	if _model:
		_base_y = _model.position.y


func update_locomotion(delta: float, speed: float, is_zombie: bool = false, is_staggered: bool = false) -> void:
	if _model == null:
		return
	if is_staggered:
		_model.rotation.x = lerp(_model.rotation.x, -0.35, delta * 10.0)
		return
	if speed > 0.15:
		var freq := (9.5 if is_zombie else 10.8) * clampf(speed / 3.0, 0.5, 1.6)
		_bob_phase += delta * freq
		_model.position.y = _base_y + absf(sin(_bob_phase)) * (0.06 if is_zombie else 0.045)
		_model.rotation.z = sin(_bob_phase) * (0.075 if is_zombie else 0.03)
		_model.rotation.x = lerp(_model.rotation.x, 0.10 if is_zombie else 0.03, delta * 6.0)
	else:
		_bob_phase += delta * 1.8
		_model.position.y = _base_y + sin(_bob_phase) * 0.012
		_model.rotation.z = lerp(_model.rotation.z, 0.0, delta * 6.0)
		_model.rotation.x = lerp(_model.rotation.x, 0.04 if is_zombie else 0.0, delta * 4.0)
