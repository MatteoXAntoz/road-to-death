class_name BarricadeComponent
extends Node
## SYS-009 Barricade durability, shake feedback, target slot guide, lock tween, and nav obstacle control.

signal damaged(hp: float, max_hp: float)
signal broken()
signal placed_in_slot(slot_id: String)

const TARGET_RING_SCENE_PATH: String = "res://assets/models/prp/ast_prp_target_ring.glb"
const LOCK_SLIDE_DURATION: float = 0.28

@export var barricade_id: String = ""
@export var max_hp: float = 120.0
@export var is_locked: bool = false
@export var is_pushable: bool = true
@export var target_slot_pos: Vector3 = Vector3.ZERO
@export var snap_radius: float = 1.15

var current_hp: float = 120.0
var is_broken: bool = false
var is_placed: bool = false
var _shake_timer: float = 0.0
var _base_local_pos: Vector3 = Vector3.ZERO
var _parent_body: Node3D = null
var _target_ring: Node3D = null
var _guide_requested: bool = false
var _slide_tween: Tween = null
var _is_sliding: bool = false


func _ready() -> void:
	_parent_body = get_parent() as Node3D
	max_hp = max_hp * GameState.get_difficulty_mult("barricade_hp")
	current_hp = max_hp
	if _parent_body:
		_base_local_pos = _parent_body.position
		_parent_body.add_to_group("barricade")
	if _guide_requested and not is_locked:
		set_target_slot(target_slot_pos, true)


func _process(delta: float) -> void:
	if _shake_timer > 0.0 and _parent_body != null and is_locked and not _is_sliding:
		_shake_timer -= delta
		var amp: float = 0.025 * (_shake_timer / 0.18)
		_parent_body.position = _base_local_pos + Vector3(randf_range(-amp, amp), 0.0, randf_range(-amp, amp))
		if _shake_timer <= 0.0:
			_parent_body.position = _base_local_pos


func set_target_slot(pos: Vector3, show_guide: bool) -> void:
	target_slot_pos = pos
	_guide_requested = show_guide
	if show_guide and not is_locked:
		if not is_inside_tree():
			return
		var ring: Node3D = _ensure_target_ring()
		if ring != null:
			ring.visible = true
			ring.global_position = pos
	else:
		_hide_target_ring()


func take_damage(amount: float) -> void:
	if is_broken:
		return
	current_hp = maxf(0.0, current_hp - amount)
	_shake_timer = 0.18
	damaged.emit(current_hp, max_hp)
	EventBus.barricade_changed.emit(barricade_id, current_hp, max_hp, is_locked)
	if _parent_body:
		AudioManager.play_sfx_3d("sfx_zombie_bang_door", _parent_body.global_position, -2.0)
	if current_hp <= 0.0:
		is_broken = true
		broken.emit()


func reinforce(amount: float) -> void:
	current_hp = minf(max_hp, current_hp + amount)
	is_broken = false
	EventBus.barricade_changed.emit(barricade_id, current_hp, max_hp, is_locked)


func lock_at_position(pos: Vector3) -> void:
	is_locked = true
	is_placed = true
	is_pushable = false
	_guide_requested = false
	_hide_target_ring()
	if _parent_body == null:
		_parent_body = get_parent() as Node3D
	if _slide_tween != null and _slide_tween.is_valid():
		_slide_tween.kill()
	if _parent_body != null:
		if is_inside_tree() and _parent_body.global_position.distance_to(pos) > 0.01:
			_is_sliding = true
			_slide_tween = create_tween()
			_slide_tween.set_trans(Tween.TRANS_CUBIC)
			_slide_tween.set_ease(Tween.EASE_OUT)
			_slide_tween.tween_property(_parent_body, "global_position", pos, LOCK_SLIDE_DURATION)
			_slide_tween.finished.connect(_on_slide_finished)
		else:
			_is_sliding = false
			_parent_body.global_position = pos
			_base_local_pos = _parent_body.position
	placed_in_slot.emit(barricade_id)
	EventBus.barricade_changed.emit(barricade_id, current_hp, max_hp, true)
	AudioManager.play_sfx_3d("sfx_door_lock", pos, 0.0)


func try_move_by(offset: Vector3) -> bool:
	if is_locked or not is_pushable or _parent_body == null:
		return false
	if _parent_body is CharacterBody3D:
		var cb: CharacterBody3D = _parent_body as CharacterBody3D
		cb.move_and_collide(offset)
	else:
		_parent_body.global_position += offset
	_base_local_pos = _parent_body.position
	if target_slot_pos != Vector3.ZERO and _parent_body.global_position.distance_to(target_slot_pos) <= snap_radius:
		lock_at_position(target_slot_pos)
		return true
	return false


func _ensure_target_ring() -> Node3D:
	if _target_ring != null and is_instance_valid(_target_ring):
		return _target_ring
	if not ResourceLoader.exists(TARGET_RING_SCENE_PATH):
		return null
	var packed: PackedScene = load(TARGET_RING_SCENE_PATH) as PackedScene
	if packed == null:
		return null
	var instance: Node = packed.instantiate()
	var ring_node: Node3D = instance as Node3D
	if ring_node == null:
		if instance != null:
			instance.queue_free()
		return null
	ring_node.name = "TargetRing"
	ring_node.top_level = true
	add_child(ring_node)
	_target_ring = ring_node
	return _target_ring


func _hide_target_ring() -> void:
	if _target_ring != null and is_instance_valid(_target_ring):
		_target_ring.visible = false


func _on_slide_finished() -> void:
	_is_sliding = false
	if _parent_body != null and is_instance_valid(_parent_body):
		_base_local_pos = _parent_body.position
