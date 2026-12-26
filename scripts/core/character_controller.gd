class_name CharacterController
extends CharacterBody3D
## Player & companion CharacterBody3D using composition (Production Script 15.1).

const CROUCH_EYE_HEIGHT: float = 1.08
const VM_FLASHLIGHT_POS: Vector3 = Vector3(0.24, -0.22, -0.44)
const VM_VIERKANT_POS: Vector3 = Vector3(-0.22, -0.24, -0.40)
const VM_SHOVE_DURATION: float = 0.28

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
var _viewmodel_rig: Node3D
var _vm_flashlight: Node3D
var _vm_vierkant: Node3D
var _pitch: float = 0.0
var _flashlight_on: bool = false
var _battery: float = 100.0
var _has_flashlight: bool = false
var _step_timer: float = 0.0
var _vm_bob_phase: float = 0.0
var _vm_bob_weight: float = 0.0
var _shove_swing_t: float = 0.0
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
	if is_instance_valid(inventory):
		inventory.changed.connect(_on_inventory_changed)
	if is_instance_valid(weapon_holder):
		weapon_holder.swung.connect(_on_weapon_swung)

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

	_setup_viewmodel_rig()

	model_node = get_node_or_null("Model") as Node3D
	_battery = balancing.flashlight_battery_max if balancing != null else 100.0
	if is_instance_valid(weapon_holder):
		weapon_holder.equipped_weapon = load("res://assets/data/weapons/ast_wpn_007_taschenlampe.tres") as WeaponData
	if is_player_controlled:
		set_ego_visual_hidden(true)
	_update_viewmodel_visibility()


func _setup_viewmodel_rig() -> void:
	if not is_instance_valid(_head_pivot):
		return
	_viewmodel_rig = _head_pivot.get_node_or_null("ViewmodelRig") as Node3D
	if _viewmodel_rig == null:
		_viewmodel_rig = Node3D.new()
		_viewmodel_rig.name = "ViewmodelRig"
		_head_pivot.add_child(_viewmodel_rig)

	_vm_flashlight = _viewmodel_rig.get_node_or_null("EgoFlashlight") as Node3D
	if _vm_flashlight == null:
		var fl_scene: PackedScene = load("res://assets/models/wpn/ast_wpn_007_ego_flashlight.glb") as PackedScene
		if fl_scene != null:
			var fl_inst: Node = fl_scene.instantiate()
			if fl_inst is Node3D:
				_vm_flashlight = fl_inst as Node3D
				_vm_flashlight.name = "EgoFlashlight"
				_vm_flashlight.position = VM_FLASHLIGHT_POS
				_vm_flashlight.visible = false
				_viewmodel_rig.add_child(_vm_flashlight)
			elif fl_inst != null:
				fl_inst.queue_free()

	_vm_vierkant = _viewmodel_rig.get_node_or_null("EgoVierkant") as Node3D
	if _vm_vierkant == null:
		var vk_scene: PackedScene = load("res://assets/models/wpn/ast_prp_010_ego_vierkant.glb") as PackedScene
		if vk_scene != null:
			var vk_inst: Node = vk_scene.instantiate()
			if vk_inst is Node3D:
				_vm_vierkant = vk_inst as Node3D
				_vm_vierkant.name = "EgoVierkant"
				_vm_vierkant.position = VM_VIERKANT_POS
				_vm_vierkant.visible = false
				_viewmodel_rig.add_child(_vm_vierkant)
			elif vk_inst != null:
				vk_inst.queue_free()


func _is_ego_active() -> bool:
	return is_player_controlled and GameState.current_state == GameState.State.GAMEPLAY_EGO


func _update_viewmodel_visibility() -> void:
	var ego_active: bool = _is_ego_active()
	if is_instance_valid(_viewmodel_rig):
		_viewmodel_rig.visible = ego_active
	if is_instance_valid(_vm_flashlight):
		_vm_flashlight.visible = ego_active and _has_flashlight
	if is_instance_valid(_vm_vierkant):
		var has_key: bool = is_instance_valid(inventory) and inventory.has_item("square_key")
		_vm_vierkant.visible = ego_active and has_key


func _on_inventory_changed(_items: Dictionary) -> void:
	_update_viewmodel_visibility()


func _on_weapon_swung(_hit_body: Node) -> void:
	if _is_ego_active() and _has_flashlight:
		_shove_swing_t = 1.0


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
	if is_instance_valid(model_node):
		model_node.visible = not hidden_in_ego
	_update_viewmodel_visibility()


func grant_flashlight(auto_on: bool = true) -> void:
	_has_flashlight = true
	if is_instance_valid(inventory):
		inventory.add_item("flashlight", 1)
	_flashlight_on = auto_on
	if is_instance_valid(flashlight):
		flashlight.visible = _flashlight_on
	_update_viewmodel_visibility()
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
	_follow_target = target if is_instance_valid(target) else null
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

	if _is_ego_active():
		_process_ego_input(delta)
		_update_interaction_ray()
	else:
		_process_ai_or_command(delta)

	var is_ego_crouching: bool = _is_ego_active() and Input.is_action_pressed("crouch")
	var target_eye_y: float = CROUCH_EYE_HEIGHT if is_ego_crouching else eye_height
	if is_instance_valid(_head_pivot):
		_head_pivot.position.y = lerpf(_head_pivot.position.y, target_eye_y, clampf(delta * 10.0, 0.0, 1.0))

	move_and_slide()
	_push_contact_barricades(delta)

	var hspeed: float = Vector2(velocity.x, velocity.z).length()
	_update_viewmodel_motion(delta, hspeed)
	if is_instance_valid(anim_driver):
		anim_driver.update_locomotion(delta, hspeed, false, false)

	if hspeed > 0.35 and is_on_floor():
		_step_timer -= delta
		if _step_timer <= 0.0:
			var is_crouch: bool = is_player_controlled and Input.is_action_pressed("crouch")
			var is_sprint: bool = is_player_controlled and Input.is_action_pressed("sprint")
			_step_timer = 0.62 if is_crouch else (0.31 if is_sprint else 0.46)
			var step_sfx: String = "sfx_step_gravel" if _on_gravel else "sfx_step_train"
			if is_player_controlled:
				AudioManager.play_sfx(step_sfx, -14.0 if is_crouch else (-5.0 if is_sprint else -9.0), randf_range(0.92, 1.08))
				var n_crouch: float = balancing.noise_crouch if balancing != null else 1.2
				var n_sprint: float = balancing.noise_sprint if balancing != null else 8.5
				var n_walk: float = balancing.noise_walk if balancing != null else 3.2
				var rad: float = n_crouch if is_crouch else (n_sprint if is_sprint else n_walk)
				if is_instance_valid(noise):
					noise.emit_noise(rad, "footstep")


func _update_viewmodel_motion(delta: float, hspeed: float) -> void:
	_update_viewmodel_visibility()
	if not is_instance_valid(_viewmodel_rig):
		return
	var ego_active: bool = _is_ego_active()
	if ego_active and is_on_floor() and hspeed > 0.25:
		var walk_ref: float = balancing.walk_speed if balancing != null else 3.2
		var speed_ratio: float = clampf(hspeed / maxf(walk_ref, 0.5), 0.4, 1.55)
		_vm_bob_phase += delta * 9.5 * speed_ratio
		_vm_bob_weight = lerpf(_vm_bob_weight, 1.0, clampf(delta * 8.0, 0.0, 1.0))
	else:
		_vm_bob_weight = lerpf(_vm_bob_weight, 0.0, clampf(delta * 8.0, 0.0, 1.0))

	var bob_x: float = cos(_vm_bob_phase * 0.5) * 0.011 * _vm_bob_weight
	var bob_y: float = sin(_vm_bob_phase) * 0.012 * _vm_bob_weight
	_viewmodel_rig.position = Vector3(bob_x, bob_y, 0.0)

	if is_instance_valid(_vm_flashlight):
		if _shove_swing_t > 0.0:
			_shove_swing_t = maxf(0.0, _shove_swing_t - delta / VM_SHOVE_DURATION)
			var phase: float = 1.0 - _shove_swing_t
			var punch: float = sin(phase * PI)
			_vm_flashlight.position = VM_FLASHLIGHT_POS + Vector3(-0.08 * punch, 0.045 * punch, -0.18 * punch)
			_vm_flashlight.rotation = Vector3(deg_to_rad(24.0) * punch, deg_to_rad(18.0) * punch, deg_to_rad(22.0) * punch)
		else:
			_vm_flashlight.position = VM_FLASHLIGHT_POS
			_vm_flashlight.rotation = Vector3.ZERO


func _process_ego_input(delta: float) -> void:
	if Input.is_action_just_pressed("flashlight"):
		toggle_flashlight()
	if Input.is_action_just_pressed("interact") and is_instance_valid(_hovered_interactable):
		_hovered_interactable.trigger(self)
	if Input.is_action_just_pressed("fire") and _has_flashlight and is_instance_valid(weapon_holder):
		var fwd: Vector3 = -get_eye_transform().basis.z
		weapon_holder.try_primary_action(get_eye_transform().origin, fwd)

	var inp: Vector2 = Input.get_vector("move_left", "move_right", "move_forward", "move_back")
	var fwd_v: Vector3 = -global_transform.basis.z
	var right_v: Vector3 = global_transform.basis.x
	var move_dir: Vector3 = right_v * inp.x - fwd_v * inp.y
	move_dir.y = 0.0
	if move_dir.length() > 1.0:
		move_dir = move_dir.normalized()

	var spd: float = balancing.walk_speed if balancing != null else 3.2
	if Input.is_action_pressed("crouch"):
		spd = balancing.crouch_speed if balancing != null else 1.75
	elif Input.is_action_pressed("sprint"):
		spd = balancing.sprint_speed if balancing != null else 5.1

	velocity.x = lerpf(velocity.x, move_dir.x * spd, delta * 14.0)
	velocity.z = lerpf(velocity.z, move_dir.z * spd, delta * 14.0)

	if move_dir.length() > 0.1:
		EventBus.tutorial_completed.emit("move")


func _process_ai_or_command(delta: float) -> void:
	velocity.x = lerpf(velocity.x, 0.0, delta * 8.0)
	velocity.z = lerpf(velocity.z, 0.0, delta * 8.0)
	if _active_command:
		var done: bool = _active_command.execute(delta)
		if done:
			_active_command = null
		return
	if _holding_position:
		return
	if not is_instance_valid(_follow_target):
		_follow_target = null
		return
	var diff: Vector3 = _follow_target.global_position - global_position
	diff.y = 0.0
	var dist: float = diff.length()
	if dist > 2.35:
		var dir: Vector3 = diff.normalized()
		var base_walk: float = balancing.walk_speed if balancing != null else 3.2
		var spd: float = base_walk * (1.15 if dist > 5.0 else 0.92)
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
