class_name BarricadeComponent
extends Node
## SYS-009 Barricade durability, shake feedback, lock state, and nav obstacle control.

signal damaged(hp: float, max_hp: float)
signal broken()
signal placed_in_slot(slot_id: String)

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
var _parent_body: Node3D


func _ready() -> void:
	_parent_body = get_parent() as Node3D
	max_hp = max_hp * GameState.get_difficulty_mult("barricade_hp")
	current_hp = max_hp
	if _parent_body:
		_base_local_pos = _parent_body.position
		_parent_body.add_to_group("barricade")


func _process(delta: float) -> void:
	if _shake_timer > 0.0 and _parent_body != null and is_locked:
		_shake_timer -= delta
		var amp := 0.025 * (_shake_timer / 0.18)
		_parent_body.position = _base_local_pos + Vector3(randf_range(-amp, amp), 0.0, randf_range(-amp, amp))
		if _shake_timer <= 0.0:
			_parent_body.position = _base_local_pos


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
	if _parent_body:
		_parent_body.global_position = pos
		_base_local_pos = _parent_body.position
	placed_in_slot.emit(barricade_id)
	EventBus.barricade_changed.emit(barricade_id, current_hp, max_hp, true)
	AudioManager.play_sfx_3d("sfx_door_lock", pos, 0.0)


func try_move_by(offset: Vector3) -> bool:
	if is_locked or not is_pushable or _parent_body == null:
		return false
	if _parent_body is CharacterBody3D:
		var cb := _parent_body as CharacterBody3D
		cb.move_and_collide(offset)
	else:
		_parent_body.global_position += offset
	_base_local_pos = _parent_body.position
	if target_slot_pos != Vector3.ZERO and _parent_body.global_position.distance_to(target_slot_pos) <= snap_radius:
		lock_at_position(target_slot_pos)
		return true
	return false
