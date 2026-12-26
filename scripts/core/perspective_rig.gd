class_name PerspectiveRig
extends Node3D
## SYS-004 Smooth Ego <-> Bird's-Eye transition & SYS-007 Camera Rig with wall collision.

const TARGET_RING_SCENE_PATH: String = "res://assets/models/prp/ast_prp_target_ring.glb"

@export var active_character: CharacterController
@export var bird_height_default: float = 16.0
@export var bird_height_min: float = 7.5
@export var bird_height_max: float = 28.0
@export var bird_pan_speed: float = 12.0
@export var transition_duration: float = 0.55

var camera: Camera3D
var is_bird_eye: bool = false
var _transitioning: bool = false
var _transition_t: float = 0.0
var _from_xform: Transform3D
var _to_xform: Transform3D
var _bird_focus: Vector3 = Vector3.ZERO
var _bird_height: float = 16.0
var _bird_yaw: float = 0.0
var _shake_amp: float = 0.0
var _cutscene_override: bool = false
var _selected_node: Node3D = null
var _command_mode: String = "move"  # move / push / hold / interact / drive
var _target_ring_scene: PackedScene = null


func _ready() -> void:
	camera = Camera3D.new()
	camera.name = "MainCamera"
	camera.fov = float(Settings.get_value("fov", 75.0))
	camera.near = 0.08
	camera.far = 1400.0
	add_child(camera)
	camera.make_current()
	var menu_cam: Camera3D = get_node_or_null("/root/Main/MenuBackdrop/MenuCam") as Camera3D
	if is_instance_valid(menu_cam):
		menu_cam.current = false
	_bird_height = bird_height_default
	EventBus.settings_applied.connect(_on_settings_applied)
	EventBus.player_damaged.connect(_on_player_damaged)
	if is_instance_valid(active_character):
		_bird_focus = active_character.global_position
		camera.global_transform = active_character.get_eye_transform()


func _exit_tree() -> void:
	if EventBus.settings_applied.is_connected(_on_settings_applied):
		EventBus.settings_applied.disconnect(_on_settings_applied)
	if EventBus.player_damaged.is_connected(_on_player_damaged):
		EventBus.player_damaged.disconnect(_on_player_damaged)


func _on_settings_applied() -> void:
	if is_instance_valid(camera) and not is_bird_eye and not _cutscene_override:
		camera.fov = float(Settings.get_value("fov", 75.0))


func _on_player_damaged(_dmg: float, _pos: Vector3, _hp: float, _max: float) -> void:
	if bool(Settings.get_value("cam_shake", true)):
		_shake_amp = 0.22


func set_active_character(ch: CharacterController) -> void:
	active_character = ch
	if is_instance_valid(ch):
		_bird_focus = ch.global_position
		if not is_bird_eye and not _cutscene_override:
			_start_transition(camera.global_transform, ch.get_eye_transform(), false)


func _set_bird_cutaway(hide_roofs: bool) -> void:
	if not is_inside_tree():
		return
	for node in get_tree().get_nodes_in_group("bird_cutaway"):
		var node_3d: Node3D = node as Node3D
		if is_instance_valid(node_3d):
			node_3d.visible = not hide_roofs


func set_cutscene_override(active: bool) -> void:
	_cutscene_override = active
	if active:
		_set_bird_cutaway(false)
	else:
		_set_bird_cutaway(is_bird_eye)


func set_cutscene_camera(xform: Transform3D, fov: float = 65.0) -> void:
	if not _cutscene_override:
		set_cutscene_override(true)
	_transitioning = false
	camera.global_transform = xform
	camera.fov = fov


func set_command_mode(mode: String) -> void:
	_command_mode = mode


func toggle_perspective() -> void:
	if _cutscene_override:
		return
	if not GameState.is_gameplay_active():
		return
	is_bird_eye = not is_bird_eye
	_set_bird_cutaway(is_bird_eye)
	AudioManager.play_ui("ui_perspective")
	if is_bird_eye:
		if is_instance_valid(active_character):
			_bird_focus = active_character.global_position
		var target: Transform3D = _compute_bird_transform()
		_start_transition(camera.global_transform, target, true)
		GameState.change_to(GameState.State.GAMEPLAY_BIRD)
	else:
		if is_instance_valid(active_character):
			_start_transition(camera.global_transform, active_character.get_eye_transform(), false)
		GameState.change_to(GameState.State.GAMEPLAY_EGO)
	EventBus.perspective_changed.emit(is_bird_eye)
	EventBus.tutorial_completed.emit("perspective")


func force_ego() -> void:
	if is_bird_eye:
		toggle_perspective()
	_set_bird_cutaway(false)
	if not is_bird_eye and is_instance_valid(active_character) and not _cutscene_override:
		camera.global_transform = active_character.get_eye_transform()


func _start_transition(from_t: Transform3D, to_t: Transform3D, to_bird: bool) -> void:
	_from_xform = from_t
	_to_xform = to_t
	_transition_t = 0.0
	_transitioning = true
	if is_instance_valid(active_character):
		active_character.set_ego_visual_hidden(not to_bird)


func _compute_bird_transform() -> Transform3D:
	var tilt: float = deg_to_rad(58.0)
	var offset: Vector3 = Vector3(
		sin(_bird_yaw) * cos(tilt) * _bird_height,
		sin(tilt) * _bird_height,
		cos(_bird_yaw) * cos(tilt) * _bird_height
	)
	var pos: Vector3 = _bird_focus + offset
	var basis: Basis = Basis.looking_at(_bird_focus - pos, Vector3.UP)
	return Transform3D(basis, pos)


func _unhandled_input(event: InputEvent) -> void:
	if _cutscene_override:
		return
	if event.is_action_pressed("toggle_perspective"):
		toggle_perspective()
		get_viewport().set_input_as_handled()
		return
	if is_bird_eye and GameState.current_state == GameState.State.GAMEPLAY_BIRD:
		if event.is_action_pressed("cam_zoom_in"):
			_bird_height = clampf(_bird_height - 1.6, bird_height_min, bird_height_max)
		elif event.is_action_pressed("cam_zoom_out"):
			_bird_height = clampf(_bird_height + 1.6, bird_height_min, bird_height_max)
		elif event is InputEventMouseButton and event.pressed:
			var mb: InputEventMouseButton = event as InputEventMouseButton
			if mb.button_index == MOUSE_BUTTON_LEFT:
				_handle_bird_select(mb.position)
			elif mb.button_index == MOUSE_BUTTON_RIGHT:
				_handle_bird_command(mb.position)
	elif not is_bird_eye and GameState.current_state == GameState.State.GAMEPLAY_EGO:
		if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED and is_instance_valid(active_character):
			var mm: InputEventMouseMotion = event as InputEventMouseMotion
			var sens: float = float(Settings.get_value("sens_ego", 0.0028))
			var inv: float = -1.0 if bool(Settings.get_value("invert_y", false)) else 1.0
			active_character.apply_look_delta(-mm.relative.x * sens, -mm.relative.y * sens * inv)


func _handle_bird_select(screen_pos: Vector2) -> void:
	var hit: Dictionary = _raycast_from_screen(screen_pos, PhysicsLayers.MASK_WORLD | PhysicsLayers.MASK_PLAYER | PhysicsLayers.MASK_PROP_PUSHABLE | PhysicsLayers.MASK_VEHICLE)
	if hit.is_empty():
		return
	var col: Node3D = hit.get("collider") as Node3D
	if is_instance_valid(col) and (col.is_in_group("player") or col.is_in_group("barricade") or col.is_in_group("vehicle")):
		_selected_node = col
		var label: String = col.name
		var detail: String = ""
		var bc: BarricadeComponent = col.get_node_or_null("BarricadeComponent") as BarricadeComponent
		if bc:
			detail = "%s: %d/%d" % [tr("hud_barricade_hp"), int(bc.current_hp), int(bc.max_hp)]
		EventBus.bird_selection_changed.emit(label, detail)
		AudioManager.play_ui("ui_click")


func _handle_bird_command(screen_pos: Vector2) -> void:
	var hit: Dictionary = _raycast_from_screen(screen_pos, PhysicsLayers.MASK_WORLD | PhysicsLayers.MASK_TRIGGER_INTERACT | PhysicsLayers.MASK_PROP_PUSHABLE)
	if hit.is_empty():
		EventBus.bird_command_error.emit("hud_no_selection")
		AudioManager.play_ui("ui_error")
		return
	var pos_val: Variant = hit.get("position", Vector3.ZERO)
	var pos: Vector3 = pos_val if pos_val is Vector3 else Vector3.ZERO
	if not is_instance_valid(active_character):
		EventBus.bird_command_error.emit("hud_no_selection")
		return
	if _command_mode == "hold":
		active_character.issue_command(HoldCommand.new(active_character))
	elif _command_mode == "push" and is_instance_valid(_selected_node) and _selected_node.is_in_group("barricade"):
		active_character.issue_command(PushCommand.new(active_character, _selected_node, pos))
		_spawn_target_ring(pos)
	else:
		active_character.issue_command(MoveCommand.new(active_character, pos))
		_spawn_target_ring(pos)
	AudioManager.play_ui("ui_confirm")


func _spawn_target_ring(world_pos: Vector3) -> void:
	if _target_ring_scene == null and ResourceLoader.exists(TARGET_RING_SCENE_PATH):
		_target_ring_scene = load(TARGET_RING_SCENE_PATH) as PackedScene
	if _target_ring_scene == null:
		return
	var ring: Node3D = _target_ring_scene.instantiate() as Node3D
	if ring == null:
		return
	var parent_node: Node = get_parent() if get_parent() != null else self
	parent_node.add_child(ring)
	ring.global_position = world_pos + Vector3(0.0, 0.03, 0.0)
	var tw: Tween = ring.create_tween()
	tw.tween_interval(2.2)
	tw.tween_callback(ring.queue_free)


func _raycast_from_screen(screen_pos: Vector2, mask: int) -> Dictionary:
	var from: Vector3 = camera.project_ray_origin(screen_pos)
	var to: Vector3 = from + camera.project_ray_normal(screen_pos) * 80.0
	var q: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(from, to)
	q.collision_mask = mask
	return get_world_3d().direct_space_state.intersect_ray(q)


func _process(delta: float) -> void:
	if _cutscene_override:
		return
	if _transitioning:
		_transition_t = minf(1.0, _transition_t + delta / maxf(transition_duration, 0.05))
		var e: float = _transition_t * _transition_t * (3.0 - 2.0 * _transition_t)
		if not is_bird_eye and is_instance_valid(active_character):
			_to_xform = active_character.get_eye_transform()
		camera.global_transform = _from_xform.interpolate_with(_to_xform, e)
		camera.fov = lerpf(58.0 if not is_bird_eye else float(Settings.get_value("fov", 75.0)), 52.0 if is_bird_eye else float(Settings.get_value("fov", 75.0)), e)
		if _transition_t >= 1.0:
			_transitioning = false
		return

	if is_bird_eye:
		var pan: Vector2 = Input.get_vector("move_left", "move_right", "move_forward", "move_back")
		var sens: float = float(Settings.get_value("sens_bird", 1.0))
		if pan.length() > 0.01:
			var forward: Vector3 = Vector3(-sin(_bird_yaw), 0.0, -cos(_bird_yaw))
			var right: Vector3 = Vector3(cos(_bird_yaw), 0.0, -sin(_bird_yaw))
			_bird_focus += (right * pan.x - forward * pan.y) * bird_pan_speed * sens * delta
			_bird_focus.x = clampf(_bird_focus.x, -30.0, 30.0)
			_bird_focus.z = clampf(_bird_focus.z, -85.0, 55.0)
		if Input.is_action_pressed("cam_rotate_left"):
			_bird_yaw += delta * 1.4
		if Input.is_action_pressed("cam_rotate_right"):
			_bird_yaw -= delta * 1.4
		camera.global_transform = _compute_bird_transform()
	elif is_instance_valid(active_character):
		var target: Transform3D = active_character.get_eye_transform()
		if _shake_amp > 0.002:
			target.origin += Vector3(randf_range(-_shake_amp, _shake_amp), randf_range(-_shake_amp, _shake_amp), 0.0)
			_shake_amp = lerpf(_shake_amp, 0.0, delta * 9.0)
		camera.global_transform = target
