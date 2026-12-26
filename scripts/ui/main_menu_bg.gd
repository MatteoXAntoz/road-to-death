extends Node3D
## Subtle moving backdrop camera for UI-WIN-001/002 framing the Steel Viaduct Bridge, Red Train & Forest.

var _cam: Camera3D
var _t: float = 0.0


func _ready() -> void:
	_cam = get_node_or_null("MenuCam") as Camera3D
	visibility_changed.connect(_on_visibility_changed)
	_sync_camera()


func _on_visibility_changed() -> void:
	_sync_camera()


func _sync_camera() -> void:
	if _cam == null:
		return
	if visible:
		_cam.make_current()
	else:
		_cam.current = false


func _process(delta: float) -> void:
	if _cam == null:
		return
	if not visible:
		if _cam.current:
			_cam.current = false
		return
	_t += delta
	_cam.position = Vector3(
		14.2 + sin(_t * 0.16) * 1.8,
		4.6 + cos(_t * 0.12) * 0.45,
		17.5 + sin(_t * 0.11) * 1.6
	)
	_cam.look_at(Vector3(-3.2, -0.4, -3.8), Vector3.UP)
