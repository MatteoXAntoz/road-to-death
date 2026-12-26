class_name InteractableComponent
extends Area3D
## SYS-008 Interactable component with prompt, blocked reason, and highlight support.

signal interacted(actor: Node)

@export var interact_id: String = ""
@export var prompt_key: String = "prompt_door_open"
@export var blocked_reason_key: String = ""
@export var is_enabled: bool = true
@export var one_shot: bool = false
@export var hold_duration: float = 0.0

var _used: bool = false
var _highlight_meshes: Array[MeshInstance3D] = []
var _highlight_mat: ShaderMaterial


func _ready() -> void:
	add_to_group("interactable")
	collision_layer = PhysicsLayers.MASK_TRIGGER_INTERACT
	collision_mask = 0
	var shader := load("res://assets/vfx/selection_highlight.gdshader") as Shader
	if shader:
		_highlight_mat = ShaderMaterial.new()
		_highlight_mat.shader = shader
	_collect_meshes(get_parent())


func _collect_meshes(root: Node) -> void:
	if root == null:
		return
	if root is MeshInstance3D:
		_highlight_meshes.append(root as MeshInstance3D)
	for c in root.get_children():
		if c is MeshInstance3D:
			_highlight_meshes.append(c as MeshInstance3D)
		elif c.get_child_count() > 0:
			for sub in c.get_children():
				if sub is MeshInstance3D:
					_highlight_meshes.append(sub as MeshInstance3D)


func can_interact() -> bool:
	return is_enabled and not (one_shot and _used) and blocked_reason_key.is_empty()


func trigger(actor: Node) -> bool:
	if not is_enabled or (one_shot and _used):
		return false
	if not blocked_reason_key.is_empty():
		AudioManager.play_ui("ui_error")
		return false
	if one_shot:
		_used = true
		is_enabled = false
		monitorable = false
		monitoring = false
		set_highlighted(false)
	interacted.emit(actor)
	return true


func set_highlighted(active: bool) -> void:
	if _highlight_mat == null:
		return
	for m in _highlight_meshes:
		if is_instance_valid(m):
			m.material_overlay = _highlight_mat if active else null
