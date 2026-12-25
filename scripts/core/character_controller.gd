class_name CharacterController
extends CharacterBody3D
## Player & companion CharacterBody3D using composition (Production Script 15.1).

@export var char_data: CharacterData
@export var is_player_controlled: bool = false
@export var eye_height: float = 1.62
@export var balancing: BalancingData

var health: HealthComponent
var inventory: InventoryComponent
var noise: NoiseEmitter
var weapon_holder: WeaponHolder
var anim_driver: AnimationDriver
var flashlight: SpotLight3D
var model_node: Node3D
var _head_pivot: Node3D
var _pitch: float = 0.0
var _flashlight_on: bool = false
var _battery: float = 100.0
var _has_flashlight: bool = false
var _step_timer: float = 0.0
var _hovered_interactable: InteractableComponent = null
var _active_command: TacticalCommand = null
var _follow_target: Node3D = null
var _holding_position: bool = false
var _gravity: float = 18.0
var _on_gravel: bool = false


func _ready() -> void:
	add_to_group("player")
	collision_layer = PhysicsLayers.MASK_PLAYER
	collision_mask = PhysicsLayers.MASK_SOLID_ACTORS | PhysicsLayers.MASK_ZOMBIE
	if balancing == null:
		balancing = load("res://assets/data/balancing.tres") as BalancingData

	health = _ensure_component("HealthComponent", HealthComponent.new()) as HealthComponent
	inventory = _ensure_component("InventoryComponent", InventoryComponent.new()) as InventoryComponent
	noise = _ensure_component("NoiseEmitter", NoiseEmitter.new()) as NoiseEmitter
	weapon_holder = _ensure_component("WeaponHolder", WeaponHolder.new()) as WeaponHolder
	anim_driver = _ensure_component("AnimationDriver", AnimationDriver.new()) as AnimationDriver

	if char_data:
		health.max_health = char_data.max_health
		health.current_health = char_data.max_health
	health.died.connect(_on_died)

	_head_pivot = get_node_or_null("HeadPivot") as Node3D
	if _head_pivot == null:
		_head_pivot = Node3D.new()
		_head_pivot.name = "HeadPivot"
		_head_pivot.position = Vector3(0.0, eye_height, 0.0)
		add_child(_head_pivot)

	flashlight = _head_pivot.get_node_or_null("Flashlight") as SpotLight3D
	if flashlight == null:
		flashlight = SpotLight3D.new()
		flashlight.name = "Flashlight"
		flashlight.light_color = Color(0.96, 0.90, 0.78)
		flashlight.light_energy = 6.5
		flashlight.spot_range = 24.0
		flashlight.spot_angle = 34.0
		flashlight.spot_attenuation = 1.2
		flashlight.shadow_enabled = true
		flashlight.visible = false
		_head_pivot.add_child(flashlight)

	model_node = get_node_or_null("Model") as Node3D
	_battery = balancing.flashlight_battery_max if balancing else 100.0
	weapon_holder.equipped_weapon = load("res://assets/data/weapons/ast_wpn_007_taschenlampe.tres") as WeaponData
	if is_player_controlled:
		set_ego_visual_hidden(true)


func _ensure_component(node_name: String, instance: Node) -> Node:
	var existing := get_node_or_null(node_name)
	if existing:
		return existing
	instance.name = node_name
	add_child(instance)
	return instance


func _on_died() -> void:
	if is_player_controlled:
		EventBus.game_over_requested.emit("gameover_caught")


func set_ego_visual_hidden(hidden_in_ego: bool) -> void:
	if model_node:
		model_node.visible = not hidden_in_ego


func grant_flashlight(auto_on: bool = true) -> void:
	_has_flashlight = true
	inventory.add_item("flashlight", 1)
	_flashlight_on = auto_on
	if flashlight:
		flashlight.visible = _flashlight_on
	EventBus.flashlight_changed.emit(_flashlight_on, _battery)


func toggle_flashlight() -> void:
	if not _has_flashlight or _battery <= 0.1:
		return
	_flashlight_on = not _flashlight_on
	if flashlight:
		flashlight.visible = _flashlight_on
	AudioManager.play_sfx("sfx_flashlight_click", -4.0)
	EventBus.flashlight_changed.emit(_flashlight_on, _battery)


func set_flashlight_dropped(dropped: bool) -> void:
	_flashlight_on = not dropped and _has_flashlight
	if flashlight:
		flashlight.visible = _flashlight_on
	EventBus.flashlight_changed.emit(_flashlight_on, _battery)


func apply_look_delta(yaw_delta: float, pitch_delta: float) -> void:
	rotate_y(yaw_delta)
	_pitch = clampf(_pitch + pitch_delta, deg_to_rad(-78.0), deg_to_rad(78.0))
	if _head_pivot:
		_head_pivot.rotation.x = _pitch


func get_eye_transform() -> Transform3D:
	if _head_pivot:
		return _head_pivot.global_transform
	return global_transform.translated(Vector3(0.0, eye_height, 0.0))


func set_follow_target(target: Node3D) -> void:
	_follow_target = target
	_holding_position = false


func hold_position() -> void:
	_holding_position = true
	_active_command = null


func set_command_destination(dest: Vector3) -> void:
	var dir := dest - global_position
	dir.y = 0.0
	if dir.length() > 0.25:
		var spd := balancing.walk_speed if balancing else 3.0
		velocity.x = dir.normalized().x * spd
		velocity.z = dir.normalized().z * spd
		look_at(global_position + dir.normalized(), Vector3.UP)


func issue_command(cmd: TacticalCommand) -> void:
	if _active_command:
		_active_command.cancel()
	_active_command = cmd
	_holding_position = false


func set_on_gravel(gravel: bool) -> void:
	_on_gravel = gravel


func _physics_process(delta: float) -> void:
	if not is_on_floor():
		velocity.y -= _gravity * delta
	else:
		velocity.y = 0.0

	if _flashlight_on and _has_flashlight:
		_battery = maxf(0.0, _battery - (balancing.flashlight_drain_per_sec if balancing else 0.35) * delta)
		if _battery <= 0.0:
			_flashlight_on = false
			if flashlight:
				flashlight.visible = false
		EventBus.flashlight_changed.emit(_flashlight_on, _battery)

	if is_player_controlled and GameState.current_state == GameState.State.GAMEPLAY_EGO:
		_process_ego_input(delta)
		_update_interaction_ray()
	else:
		_process_ai_or_command(delta)

	move_and_slide()
	_push_contact_barricades(delta)

	var hspeed := Vector2(velocity.x, velocity.z).length()
	if anim_driver:
		anim_driver.update_locomotion(delta, hspeed, false, false)

	if hspeed > 0.35 and is_on_floor():
		_step_timer -= delta
		if _step_timer <= 0.0:
			var is_crouch := is_player_controlled and Input.is_action_pressed("crouch")
			var is_sprint := is_player_controlled and Input.is_action_pressed("sprint")
			_step_timer = 0.62 if is_crouch else (0.31 if is_sprint else 0.46)
			var step_sfx := "sfx_step_gravel" if _on_gravel else "sfx_step_train"
			if is_player_controlled:
				AudioManager.play_sfx(step_sfx, -14.0 if is_crouch else (-5.0 if is_sprint else -9.0), randf_range(0.92, 1.08))
				var rad := balancing.noise_crouch if is_crouch else (balancing.noise_sprint if is_sprint else balancing.noise_walk)
				noise.emit_noise(rad, "footstep")


func _process_ego_input(delta: float) -> void:
	if Input.is_action_just_pressed("flashlight"):
		toggle_flashlight()
	if Input.is_action_just_pressed("interact") and _hovered_interactable:
		_hovered_interactable.trigger(self)
	if Input.is_action_just_pressed("fire") and _has_flashlight:
		var fwd := -get_eye_transform().basis.z
		weapon_holder.try_primary_action(get_eye_transform().origin, fwd)

	var inp := Input.get_vector("move_left", "move_right", "move_forward", "move_back")
	var fwd_v := -global_transform.basis.z
	var right_v := global_transform.basis.x
	var move_dir := (right_v * inp.x - fwd_v * inp.y)
	move_dir.y = 0.0
	if move_dir.length() > 1.0:
		move_dir = move_dir.normalized()

	var spd := balancing.walk_speed if balancing else 3.2
	if Input.is_action_pressed("crouch"):
		spd = balancing.crouch_speed if balancing else 1.75
	elif Input.is_action_pressed("sprint"):
		spd = balancing.sprint_speed if balancing else 5.1

	velocity.x = lerpf(velocity.x, move_dir.x * spd, delta * 14.0)
	velocity.z = lerpf(velocity.z, move_dir.z * spd, delta * 14.0)

	if move_dir.length() > 0.1:
		EventBus.tutorial_completed.emit("move")


func _process_ai_or_command(delta: float) -> void:
	velocity.x = lerpf(velocity.x, 0.0, delta * 8.0)
	velocity.z = lerpf(velocity.z, 0.0, delta * 8.0)
	if _active_command:
		var done := _active_command.execute(delta)
		if done:
			_active_command = null
		return
	if _holding_position or _follow_target == null:
		return
	var diff := _follow_target.global_position - global_position
	diff.y = 0.0
	var dist := diff.length()
	if dist > 2.35:
		var dir := diff.normalized()
		var spd := balancing.walk_speed * (1.15 if dist > 5.0 else 0.92)
		velocity.x = dir.x * spd
		velocity.z = dir.z * spd
		rotation.y = lerp_angle(rotation.y, atan2(-dir.x, -dir.z), delta * 6.0)


func _push_contact_barricades(delta: float) -> void:
	if not is_player_controlled:
		return
	var pushing_input := Input.is_action_pressed("push_pull") or Input.is_action_pressed("interact")
	for i in range(get_slide_collision_count()):
		var col := get_slide_collision(i)
		var collider := col.get_collider()
		if collider and collider.is_in_group("barricade"):
			var bc := collider.get_node_or_null("BarricadeComponent") as BarricadeComponent
			if bc and bc.is_pushable and not bc.is_locked:
				var push_dir := -col.get_normal()
				push_dir.y = 0.0
				if push_dir.length() > 0.05 and (pushing_input or Vector2(velocity.x, velocity.z).length() > 0.4):
					var spd := balancing.push_speed if balancing else 1.45
					bc.try_move_by(push_dir.normalized() * spd * delta)
					EventBus.tutorial_completed.emit("push")


func _update_interaction_ray() -> void:
	var eye := get_eye_transform()
	var q := PhysicsRayQueryParameters3D.create(eye.origin, eye.origin - eye.basis.z * 3.1)
	q.collision_mask = PhysicsLayers.MASK_TRIGGER_INTERACT
	q.collide_with_areas = true
	q.collide_with_bodies = false
	var hit := get_world_3d().direct_space_state.intersect_ray(q)
	var next_int: InteractableComponent = null
	if not hit.is_empty() and hit["collider"] is InteractableComponent:
		var ic := hit["collider"] as InteractableComponent
		if ic.is_enabled:
			next_int = ic
	if next_int != _hovered_interactable:
		if is_instance_valid(_hovered_interactable):
			_hovered_interactable.set_highlighted(false)
		_hovered_interactable = next_int
		if is_instance_valid(_hovered_interactable):
			_hovered_interactable.set_highlighted(true)
			EventBus.interact_prompt_changed.emit(_hovered_interactable.prompt_key, _hovered_interactable.blocked_reason_key, true)
		else:
			EventBus.interact_prompt_changed.emit("", "", false)
	elif is_instance_valid(_hovered_interactable):
		EventBus.interact_prompt_changed.emit(_hovered_interactable.prompt_key, _hovered_interactable.blocked_reason_key, true)
