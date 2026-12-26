class_name ZombieController
extends CharacterBody3D
## SYS-017 Zombie AI State Machine with noise hearing, sight, patrol, barricade attacks & staggered updates.

enum ZState { IDLE, PATROL, INVESTIGATE_NOISE, CHASE, ATTACK_BARRICADE, ATTACK_TARGET, STAGGERED, TRAPPED, DEAD }

@export var zombie_data: ZombieData
@export var zombie_id: String = "AST-ZOM-007"
@export var patrol_points: Array[Vector3] = []
@export var initial_trapped: bool = false

var state: int = ZState.IDLE
var target_actor: Node3D = null
var target_barricade: BarricadeComponent = null
var investigate_pos: Vector3 = Vector3.ZERO
var nav_agent: NavigationAgent3D
var anim_driver: AnimationDriver
var _patrol_idx: int = 0
var _stagger_timer: float = 0.0
var _stagger_pulse_timer: float = 0.0
var _stagger_vel: Vector3 = Vector3.ZERO
var _attack_cooldown: float = 0.0
var _groan_timer: float = 3.5
var _ai_tick_timer: float = 0.0
var _active_for_ai: bool = true
var _gravity: float = 18.0


func _ready() -> void:
	add_to_group("zombie")
	collision_layer = PhysicsLayers.MASK_ZOMBIE
	collision_mask = PhysicsLayers.MASK_SOLID_ACTORS | PhysicsLayers.MASK_PLAYER
	nav_agent = get_node_or_null("NavigationAgent3D") as NavigationAgent3D
	anim_driver = get_node_or_null("AnimationDriver") as AnimationDriver
	if not EventBus.noise_made.is_connected(_on_noise_made):
		EventBus.noise_made.connect(_on_noise_made)
	if initial_trapped:
		state = ZState.TRAPPED
	elif not patrol_points.is_empty():
		state = ZState.PATROL
	_ai_tick_timer = randf_range(0.0, 0.25)


func _exit_tree() -> void:
	if EventBus.noise_made.is_connected(_on_noise_made):
		EventBus.noise_made.disconnect(_on_noise_made)


func set_trapped(trapped: bool) -> void:
	state = ZState.TRAPPED if trapped else ZState.PATROL


func set_ai_active(active: bool) -> void:
	_active_for_ai = active


func lure_to(pos: Vector3) -> void:
	if state == ZState.TRAPPED or state == ZState.DEAD:
		return
	investigate_pos = pos
	state = ZState.INVESTIGATE_NOISE
	if nav_agent:
		nav_agent.target_position = pos


func apply_stagger(push_vel: Vector3, duration: float = 1.65) -> void:
	if state == ZState.DEAD:
		return
	state = ZState.STAGGERED
	_stagger_timer = duration
	_stagger_pulse_timer = 0.20
	var horiz: Vector3 = Vector3(push_vel.x, 0.0, push_vel.z)
	if horiz.length() < 0.1:
		horiz = global_transform.basis.z * 3.8
	_stagger_vel = horiz * 1.35
	if is_on_floor():
		velocity.y = 2.1
	AudioManager.play_sfx_3d("sfx_zombie_snarl", global_position, -2.0, randf_range(0.9, 1.1))


func _on_noise_made(world_pos: Vector3, radius: float, _source_id: String) -> void:
	if not _active_for_ai or state in [ZState.TRAPPED, ZState.DEAD, ZState.STAGGERED]:
		return
	var mult := zombie_data.hear_radius_mult if zombie_data else 1.0
	if global_position.distance_to(world_pos) <= radius * mult:
		lure_to(world_pos)


func _physics_process(delta: float) -> void:
	if not is_on_floor():
		velocity.y -= _gravity * delta
	elif velocity.y < 0.0:
		velocity.y = 0.0

	if not _active_for_ai or state == ZState.DEAD:
		return

	if _attack_cooldown > 0.0:
		_attack_cooldown -= delta

	_groan_timer -= delta
	if _groan_timer <= 0.0 and state in [ZState.PATROL, ZState.CHASE, ZState.TRAPPED, ZState.INVESTIGATE_NOISE]:
		_groan_timer = randf_range(4.0, 9.0)
		AudioManager.play_sfx_3d("sfx_zombie_groan" if state != ZState.CHASE else "sfx_zombie_snarl", global_position, -7.0, randf_range(0.85, 1.15), 24.0)

	if state == ZState.TRAPPED:
		velocity.x = 0.0
		velocity.z = 0.0
		if anim_driver:
			anim_driver.play_pound_door(delta)
		return

	if state == ZState.STAGGERED:
		_stagger_timer -= delta
		velocity.x = _stagger_vel.x
		velocity.z = _stagger_vel.z
		if _stagger_pulse_timer > 0.0:
			_stagger_pulse_timer -= delta
		else:
			_stagger_vel = _stagger_vel.lerp(Vector3.ZERO, delta * 6.5)
		move_and_slide()
		if anim_driver:
			anim_driver.update_locomotion(delta, 0.0, true, true)
		if _stagger_timer <= 0.0:
			state = ZState.CHASE if is_instance_valid(target_actor) else ZState.PATROL
		return

	_ai_tick_timer -= delta
	if _ai_tick_timer <= 0.0:
		_ai_tick_timer = 0.16  # Staggered AI updates (SYS-024)
		_evaluate_sensors()

	var spd: float = zombie_data.move_speed if zombie_data else 2.2
	match state:
		ZState.IDLE:
			velocity.x = lerpf(velocity.x, 0.0, delta * 8.0)
			velocity.z = lerpf(velocity.z, 0.0, delta * 8.0)
		ZState.PATROL:
			if not patrol_points.is_empty():
				var dest: Vector3 = patrol_points[_patrol_idx]
				if global_position.distance_to(dest) < 0.8:
					_patrol_idx = (_patrol_idx + 1) % patrol_points.size()
				else:
					_steer_toward(dest, spd * 0.55, delta)
		ZState.INVESTIGATE_NOISE:
			if global_position.distance_to(investigate_pos) < 1.1:
				state = ZState.PATROL if not patrol_points.is_empty() else ZState.IDLE
			else:
				_steer_toward(investigate_pos, spd * 0.82, delta)
		ZState.CHASE:
			if is_instance_valid(target_actor):
				var dist: float = global_position.distance_to(target_actor.global_position)
				if dist < 1.45:
					_try_attack_actor(target_actor)
					velocity.x = 0.0
					velocity.z = 0.0
				else:
					_steer_toward(target_actor.global_position, spd, delta)
			else:
				state = ZState.PATROL
		ZState.ATTACK_BARRICADE:
			velocity.x = 0.0
			velocity.z = 0.0
			if is_instance_valid(target_barricade) and target_barricade.is_locked and not target_barricade.is_broken:
				var bar_parent: Node3D = target_barricade.get_parent() as Node3D
				if is_instance_valid(bar_parent):
					var to_bar: Vector3 = bar_parent.global_position - global_position
					to_bar.y = 0.0
					if to_bar.length() > 0.05:
						var dir: Vector3 = to_bar.normalized()
						rotation.y = lerp_angle(rotation.y, atan2(-dir.x, -dir.z), delta * 8.0)
				if _attack_cooldown <= 0.0:
					_attack_cooldown = 1.35
					target_barricade.take_damage(zombie_data.barricade_damage if zombie_data else 10.0)
			else:
				target_barricade = null
				state = ZState.CHASE if is_instance_valid(target_actor) else ZState.PATROL

	move_and_slide()
	if state == ZState.CHASE:
		_check_chase_barricade_collision()
	if anim_driver:
		if state == ZState.ATTACK_BARRICADE:
			anim_driver.play_pound_door(delta)
		else:
			anim_driver.update_locomotion(delta, Vector2(velocity.x, velocity.z).length(), true, false)


func _check_chase_barricade_collision() -> void:
	for i: int in range(get_slide_collision_count()):
		var col: KinematicCollision3D = get_slide_collision(i)
		var collider: Node = col.get_collider() as Node
		if collider != null and collider.is_in_group("barricade"):
			var bc: BarricadeComponent = collider.get_node_or_null("BarricadeComponent") as BarricadeComponent
			if is_instance_valid(bc) and bc.is_locked and not bc.is_broken:
				target_barricade = bc
				state = ZState.ATTACK_BARRICADE
				velocity.x = 0.0
				velocity.z = 0.0
				return


func _evaluate_sensors() -> void:
	if state == ZState.INVESTIGATE_NOISE:
		return
	var sight := zombie_data.sight_range if zombie_data else 11.0
	var players := get_tree().get_nodes_in_group("player")
	var closest: Node3D = null
	var best_d := sight
	for p in players:
		var pn := p as Node3D
		if pn and is_instance_valid(pn):
			var d := global_position.distance_to(pn.global_position)
			if d < best_d:
				best_d = d
				closest = pn
	if closest and state != ZState.TRAPPED:
		target_actor = closest
		state = ZState.CHASE


func _steer_toward(dest: Vector3, spd: float, delta: float) -> void:
	var target_pos := dest
	if nav_agent and nav_agent.is_navigation_finished() == false:
		nav_agent.target_position = dest
		var nxt := nav_agent.get_next_path_position()
		if nxt.distance_to(global_position) > 0.2:
			target_pos = nxt
	var diff := target_pos - global_position
	diff.y = 0.0
	if diff.length() > 0.15:
		var dir := diff.normalized()
		velocity.x = dir.x * spd
		velocity.z = dir.z * spd
		rotation.y = lerp_angle(rotation.y, atan2(-dir.x, -dir.z), delta * 7.0)


func _try_attack_actor(actor: Node3D) -> void:
	if _attack_cooldown > 0.0:
		return
	_attack_cooldown = 1.25
	var hc := actor.get_node_or_null("HealthComponent") as HealthComponent
	if hc:
		var is_p := (actor is CharacterController and (actor as CharacterController).is_player_controlled)
		hc.apply_damage(zombie_data.attack_damage if zombie_data else 14.0, global_position, is_p)
		AudioManager.play_sfx_3d("sfx_zombie_snarl", global_position, 0.0)
