class_name VehicleTrainController
extends Node3D
## SYS-010 Train & Rear Wagon Puzzle controller for Level 1 (Scene 1.6 & 1.10).
## Moves riders/interior objects synchronously with the train during slow tunnel drive!

signal train_arrived_at_workers()
signal wagon_reached_block_zone()
signal wagon_sealed_side_passage()

@export var rear_wagon_path: NodePath
@export var switch_lever_path: NodePath
@export var handbrake_wheel_path: NodePath

var rear_wagon: Node3D
var switch_lever_mesh: Node3D
var handbrake_wheel: Node3D

var riders: Array[Node3D] = []
var handbrake_released: bool = false
var coupler_opened: bool = false
var switch_set_to_siding: bool = false
var wagon_rolling: bool = false
var chocks_placed: bool = false
var train_driving: bool = false

var _train_drive_progress: float = 0.0
var _wagon_progress: float = 0.0
var _train_start_z: float = 0.0
var _train_drive_distance: float = 12.0
var _wagon_start_pos: Vector3 = Vector3.ZERO
var _wagon_target_pos: Vector3 = Vector3(4.1, 0.35, -34.2)
var _wagon_start_rot_y: float = 0.0
var _wagon_target_rot_y: float = -0.32


func _ready() -> void:
	if not rear_wagon_path.is_empty():
		rear_wagon = get_node_or_null(rear_wagon_path) as Node3D
	if not switch_lever_path.is_empty():
		switch_lever_mesh = get_node_or_null(switch_lever_path) as Node3D
	if not handbrake_wheel_path.is_empty():
		handbrake_wheel = get_node_or_null(handbrake_wheel_path) as Node3D
	_train_start_z = position.z


func set_riders(nodes: Array[Node3D]) -> void:
	riders = nodes


func start_slow_drive() -> void:
	if train_driving or _train_drive_progress >= 1.0:
		return
	train_driving = true
	AudioManager.play_sfx("sfx_train_run", -2.0)


func release_handbrake() -> void:
	handbrake_released = true
	if handbrake_wheel:
		var tw := create_tween()
		tw.tween_property(handbrake_wheel, "rotation:z", handbrake_wheel.rotation.z + TAU * 1.5, 0.7)
	AudioManager.play_sfx_3d("sfx_handbrake", rear_wagon.global_position if rear_wagon else global_position, 0.0)
	EventBus.noise_made.emit(rear_wagon.global_position if rear_wagon else global_position, 8.0, "handbrake")


func open_coupler() -> void:
	coupler_opened = true
	AudioManager.play_sfx_3d("sfx_coupler_open", rear_wagon.global_position if rear_wagon else global_position, 1.0)
	EventBus.noise_made.emit(rear_wagon.global_position if rear_wagon else global_position, 14.0, "coupler")


func flip_switch() -> void:
	switch_set_to_siding = not switch_set_to_siding
	if switch_lever_mesh:
		var tw := create_tween()
		tw.tween_property(switch_lever_mesh, "rotation:z", 0.35 if switch_set_to_siding else -0.35, 0.35)
	AudioManager.play_sfx_3d("sfx_switch_lever", switch_lever_mesh.global_position if switch_lever_mesh else global_position, 0.0)
	EventBus.noise_made.emit(switch_lever_mesh.global_position if switch_lever_mesh else global_position, 9.0, "switch")


func start_wagon_roll() -> void:
	if rear_wagon == null or not (handbrake_released and coupler_opened and switch_set_to_siding):
		return
	wagon_rolling = true
	_wagon_progress = 0.0
	_wagon_start_pos = rear_wagon.global_position
	_wagon_start_rot_y = rear_wagon.global_rotation.y
	AudioManager.play_sfx_3d("sfx_wagon_roll", rear_wagon.global_position, 0.0)


func place_chocks() -> void:
	chocks_placed = true
	wagon_rolling = false
	if rear_wagon:
		rear_wagon.global_position = _wagon_target_pos
		rear_wagon.global_rotation.y = _wagon_target_rot_y
	AudioManager.play_sfx_3d("sfx_chock_place", _wagon_target_pos, 1.0)
	wagon_sealed_side_passage.emit()


func _process(delta: float) -> void:
	if train_driving:
		var prev_z := position.z
		_train_drive_progress = minf(1.0, _train_drive_progress + delta * 0.20)
		var eased := _train_drive_progress * _train_drive_progress * (3.0 - 2.0 * _train_drive_progress)
		position.z = lerpf(_train_start_z, _train_start_z - _train_drive_distance, eased)
		var dz := position.z - prev_z
		for r in riders:
			if is_instance_valid(r):
				r.global_position.z += dz
		if _train_drive_progress >= 1.0:
			train_driving = false
			AudioManager.play_sfx("sfx_train_brake", -1.0)
			train_arrived_at_workers.emit()

	if wagon_rolling and rear_wagon and not chocks_placed:
		_wagon_progress = minf(1.0, _wagon_progress + delta * 0.26)
		var e := _wagon_progress * _wagon_progress * (3.0 - 2.0 * _wagon_progress)
		var p := _wagon_start_pos.lerp(_wagon_target_pos, e)
		p.y = _wagon_start_pos.y
		rear_wagon.global_position = p
		rear_wagon.global_rotation.y = lerpf(_wagon_start_rot_y, _wagon_target_rot_y, e)
		if _wagon_progress >= 0.85:
			wagon_reached_block_zone.emit()
		if _wagon_progress >= 1.0:
			wagon_rolling = false
