extends Node3D
## Subtle moving train/tunnel backdrop camera for UI-WIN-001/002.

var _cam: Camera3D
var _t: float = 0.0


func _ready() -> void:
	_cam = get_node_or_null("MenuCam") as Camera3D


func _process(delta: float) -> void:
	if not visible or _cam == null:
		return
	_t += delta
	_cam.position = Vector3(5.8 + sin(_t * 0.22) * 0.9, 2.7 + cos(_t * 0.16) * 0.25, 13.5 + sin(_t * 0.14) * 1.4)
	_cam.look_at(Vector3(0.0, 2.0, -4.0), Vector3.UP)
