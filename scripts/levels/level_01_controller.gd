extends Node3D
## Complete Level 1 orchestrator: "Der Zug im Tunnel" (SCN-L01-001 to SCN-L01-011).
## Revised canon: Marek Dorn & Lena Hart in the train, Elias Voss in the maintenance shaft.
## Non-lethal containment: zombies are staggered/trapped/distracted, never killed.
## Synced with widened proportional 3.60m x 21.0m TrainRig, 36.5s Steel Viaduct Bridge intro,
## Firewatch-style 3D exterior world, physical non-clipping rear-wagon puzzle, and F5+F6 boot safety.

@onready var perspective_rig: PerspectiveRig = $PerspectiveRig
@onready var switch_mgr: CharacterSwitchManager = $CharacterSwitchManager
@onready var cutscene_player: CutscenePlayer = $CutscenePlayer
@onready var objective_mgr: ObjectiveManager = $ObjectiveManager
@onready var train_ctrl: VehicleTrainController = $TrainRig
@onready var marek: CharacterController = $Characters/Marek
@onready var lena: CharacterController = $Characters/Lena
@onready var elias: CharacterController = $Characters/Elias
@onready var zombie_passenger: ZombieController = $Zombies/ZombiePassenger
@onready var zombie_worker_1: ZombieController = $Zombies/ZombieWorker1
@onready var zombie_worker_2: ZombieController = $Zombies/ZombieWorker2
@onready var cart_barricade: CharacterBody3D = $Props/LuggageCart
@onready var suitcase_a: CharacterBody3D = $Props/SuitcaseA
@onready var stroller_prop: CharacterBody3D = $Props/Stroller
@onready var door_rear_ctrl: DoorController = $TrainRig/DoorRear as DoorController
@onready var door_cab_ctrl: DoorController = $TrainRig/DoorCab as DoorController
@onready var door_side_ctrl: DoorController = $TrainRig/DoorSide as DoorController
@onready var door_rear_hinge: Node3D = $TrainRig/DoorRear/Hinge
@onready var door_cab_hinge: Node3D = $TrainRig/DoorCab/Hinge
@onready var door_side_hinge: Node3D = $TrainRig/DoorSide/Hinge
@onready var grate_hinge: Node3D = $TunnelWorld/MaintenanceGrate/Hinge
@onready var intro_ext_train: Node3D = $TunnelWorld/IntroExteriorTrain
@onready var dropped_flashlight_light: SpotLight3D = $TrainRig/DroppedFlashlightLight
@onready var phone_alarm_light: OmniLight3D = $TrainRig/PhoneDropZone/AlarmLight
@onready var phone_placed_model: Node3D = $TrainRig/PhoneDropZone/PlacedPhoneModel
@onready var lena_suitcase_stack: Node3D = $TrainRig/LenaSuitcaseStack
@onready var city_explosion_vfx: CityExplosionVFX = $Effects/CityExplosionVFX as CityExplosionVFX
@onready var brake_sparks: GPUParticles3D = $TrainRig/BrakeSparks
@onready var nav_region: NavigationRegion3D = $NavigationRegion3D
@onready var world_env: WorldEnvironment = $WorldEnvironment
@onready var emergency_lights_root: Node3D = $TrainRig/EmergencyLights
@onready var dark_wagon_trigger: Area3D = $TrainRig/RearWagon/DarkWagonAmbushTrigger

var _has_flashlight: bool = false
var _has_square_key: bool = false
var _has_wrench: bool = false
var _has_phone: bool = false
var _rear_door_opened: bool = false
var _rear_door_closed_locked: bool = false
var _ambush_triggered: bool = false
var _cab_door_locked: bool = false
var _phone_placed: bool = false
var _side_door_opened: bool = false
var _wagon_sealed: bool = false
var _lena_talked: bool = false
var _elias_registered: bool = false
var _radio_phase: int = 0
var _flicker_t: float = 0.0
var _bang_timer: float = 3.5
var _scene_stage: int = 1
var _phone_pulse_t: float = 0.0
var _hud_sync_t: float = 0.0
var _intro_train_tween: Tween = null


func _ready() -> void:
	GameState.current_level_id = "level_01"
	GameState.current_checkpoint = "SCN-L01-001"
	if nav_region and nav_region.navigation_mesh:
		call_deferred("_bake_nav")

	# Register characters (Elias is NOT registered until met in Scene 1.11 so he is not spoiled!)
	switch_mgr.perspective_rig = perspective_rig
	switch_mgr.add_to_group("character_switch")
	perspective_rig.add_to_group("perspective_rig")
	marek.is_player_controlled = true
	lena.is_player_controlled = false
	elias.is_player_controlled = false
	switch_mgr.register_character(marek)
	switch_mgr.register_character(lena)
	perspective_rig.set_active_character(marek)

	# Keep all train occupants & movable train props synced when the train drives in Scene 1.6!
	train_ctrl.set_riders([marek, lena, zombie_passenger, cart_barricade, suitcase_a, stroller_prop])

	# DoorCab starts OPEN so Marek walks freely into passenger car 1 in Scene 1.1
	if door_cab_ctrl != null:
		door_cab_ctrl.set_open(true, 78.0, 0.0)
	else:
		door_cab_hinge.rotation.y = deg_to_rad(78.0)

	# Register all 11 objectives (SCN-L01-001..011)
	var obj_keys: Array = [
		["OBJ-L01-001", "obj_l01_001"],
		["OBJ-L01-002", "obj_l01_002"],
		["OBJ-L01-003", "obj_l01_003"],
		["OBJ-L01-004", "obj_l01_004"],
		["OBJ-L01-005", "obj_l01_005"],
		["OBJ-L01-006", "obj_l01_006"],
		["OBJ-L01-007", "obj_l01_007"],
		["OBJ-L01-008", "obj_l01_008"],
		["OBJ-L01-009", "obj_l01_009"],
		["OBJ-L01-010", "obj_l01_010"],
		["OBJ-L01-011", "obj_l01_011"],
	]
	for i: int in range(obj_keys.size()):
		var entry: Array = obj_keys[i] as Array
		objective_mgr.register_objective(String(entry[0]), String(entry[1]), i == 0)

	# Ensure distinct localized prompt keys on every pickup and movable barricade prop
	_set_prompt_key($TrainRig/Pickups/FlashlightPickup/Interactable, "prompt_pickup_flashlight")
	_set_prompt_key($TrainRig/Pickups/SquareKeyPickup/Interactable, "prompt_pickup_key")
	_set_prompt_key($TrainRig/Pickups/WrenchPickup/Interactable, "prompt_pickup_wrench")
	_set_prompt_key($TrainRig/Pickups/PhonePickup/Interactable, "prompt_pickup_phone")
	_set_prompt_key($Props/LuggageCart/Interactable, "prompt_push_cart")

	# Wire interactables
	_connect_interactable($TrainRig/Pickups/FlashlightPickup/Interactable, _on_pickup_flashlight)
	_connect_interactable($TrainRig/Pickups/SquareKeyPickup/Interactable, _on_pickup_key)
	_connect_interactable($TrainRig/Pickups/WrenchPickup/Interactable, _on_pickup_wrench)
	_connect_interactable($TrainRig/Pickups/PhonePickup/Interactable, _on_pickup_phone)
	_connect_interactable($Characters/Lena/Interactable, _on_talk_lena)
	_connect_interactable($Characters/Elias/Interactable, _on_talk_elias)
	_connect_interactable($TrainRig/RadioPanel/Interactable, _on_use_radio)
	_connect_interactable($TrainRig/ThrottleLever/Interactable, _on_pull_throttle)
	_connect_interactable($TrainRig/DoorRear/Hinge/Body/Interactable, _on_door_rear)
	_connect_interactable($TrainRig/DoorCab/Hinge/Body/Interactable, _on_door_cab)
	_connect_interactable($TrainRig/DoorSide/Hinge/Body/Interactable, _on_door_side)
	_connect_interactable($TrainRig/PhoneDropZone/Interactable, _on_place_phone)
	_connect_interactable($TrainRig/RearWagon/HandbrakeMount/Interactable, _on_handbrake)
	_connect_interactable($TrainRig/CouplerMount/Interactable, _on_coupler)
	_connect_interactable($TunnelWorld/SwitchLever/Interactable, _on_switch)
	_connect_interactable($TunnelWorld/RollZone/Interactable, _on_roll_wagon)
	_connect_interactable($TunnelWorld/ChockZone/Interactable, _on_place_chocks)
	_connect_interactable($TunnelWorld/MaintenanceGrate/Hinge/Body/Interactable, _on_open_grate)
	_connect_interactable($Props/LuggageCart/Interactable, _on_cart_interact)
	_connect_interactable($Props/SuitcaseA/Interactable, _on_push_aisle_prop)
	_connect_interactable($Props/Stroller/Interactable, _on_push_aisle_prop)

	if dark_wagon_trigger:
		dark_wagon_trigger.body_entered.connect(_on_dark_wagon_entered)

	# Barricade snap listener (starts targeted at DoorRear of widened TrainRig: z = +3.75)
	var cart_bc: BarricadeComponent = cart_barricade.get_node_or_null("BarricadeComponent") as BarricadeComponent
	if cart_bc:
		cart_bc.barricade_id = "luggage_cart"
		cart_bc.target_slot_pos = Vector3(0.0, 0.35, 3.75)
		cart_bc.placed_in_slot.connect(_on_cart_placed_in_slot)

	train_ctrl.train_arrived_at_workers.connect(_on_train_arrived_workers)
	train_ctrl.wagon_sealed_side_passage.connect(_on_wagon_sealed)

	EventBus.cutscene_world_action.connect(_on_world_action)
	cutscene_player.cutscene_finished.connect(_on_cutscene_finished)
	cutscene_player.load_json_bank("res://assets/data/cutscenes/level_01_cutscenes.json")

	zombie_passenger.set_ai_active(false)
	zombie_worker_1.set_ai_active(false)
	zombie_worker_2.set_ai_active(false)

	AudioManager.set_ambience("amb_rain_light", true, -6.0)
	AudioManager.set_ambience("amb_tunnel_drips", true, -4.0)

	# Restore saved stage/checkpoint if loaded from SaveSystem (supports both level_state & checkpoint fallback!)
	var loaded_stage: int = 1
	var loaded_data: Dictionary = SaveSystem.last_loaded_data
	if not loaded_data.is_empty():
		var state_val: Variant = loaded_data.get("level_state", {})
		if typeof(state_val) == TYPE_DICTIONARY:
			var state_dict: Dictionary = state_val as Dictionary
			loaded_stage = int(state_dict.get("stage", 0))
		if loaded_stage <= 1:
			var cp_str: String = String(loaded_data.get("checkpoint", ""))
			if cp_str.begins_with("SCN-L01-"):
				var tail_str: String = cp_str.substr(8)
				if tail_str.is_valid_int():
					loaded_stage = int(tail_str)
		SaveSystem.last_loaded_data = {}

	if loaded_stage > 1:
		call_deferred("_restore_checkpoint_stage", loaded_stage)
	else:
		call_deferred("_start_opening")


func _exit_tree() -> void:
	if EventBus.cutscene_world_action.is_connected(_on_world_action):
		EventBus.cutscene_world_action.disconnect(_on_world_action)


func _bake_nav() -> void:
	if nav_region and nav_region.navigation_mesh:
		nav_region.bake_navigation_mesh(false)


func _start_opening() -> void:
	switch_mgr.refresh_roster()
	objective_mgr.refresh_all_objectives()
	cutscene_player.play_cutscene("SCN-L01-001")


func _dim_ambient_for_tunnel() -> void:
	if world_env != null and world_env.environment != null:
		world_env.environment.ambient_light_energy = 0.26
		world_env.environment.volumetric_fog_enabled = false
		world_env.environment.fog_light_color = Color(0.14, 0.20, 0.28, 1.0)
		world_env.environment.fog_density = 0.014


func _restore_checkpoint_stage(stage: int) -> void:
	_scene_stage = clampi(stage, 2, 11)
	if intro_ext_train:
		intro_ext_train.visible = false
	if emergency_lights_root:
		emergency_lights_root.visible = true
	_dim_ambient_for_tunnel()
	var cart_bc: BarricadeComponent = cart_barricade.get_node_or_null("BarricadeComponent") as BarricadeComponent
	if _scene_stage >= 2:
		_has_flashlight = true
		_has_square_key = true
		marek.grant_flashlight(true)
		marek.inventory.add_item("square_key", 1)
		_disable_pickup($TrainRig/Pickups/FlashlightPickup)
		_disable_pickup($TrainRig/Pickups/SquareKeyPickup)
	if _scene_stage >= 3:
		_lena_talked = true
	if _scene_stage >= 5:
		_rear_door_opened = true
		_rear_door_closed_locked = true
		_ambush_triggered = true
		_radio_phase = 1
		if door_rear_ctrl:
			door_rear_ctrl.set_open(false, 0.0, 0.0)
		if lena_suitcase_stack:
			lena_suitcase_stack.visible = true
		zombie_passenger.set_trapped(true)
		zombie_passenger.global_position = Vector3(0.0, 0.36, train_ctrl.position.z + 6.6)
		if _scene_stage <= 7 and cart_bc != null:
			cart_barricade.global_position = Vector3(0.0, 0.35, train_ctrl.position.z + 3.75)
			cart_bc.is_locked = true
			cart_bc.is_pushable = false
	if _scene_stage >= 6:
		_radio_phase = 2
	if _scene_stage >= 7:
		var ti: InteractableComponent = $TrainRig/ThrottleLever/Interactable as InteractableComponent
		if ti != null:
			ti.blocked_reason_key = ""
	if _scene_stage >= 8:
		train_ctrl.position.z = -14.0
		train_ctrl.mark_already_driven()
		var tz: float = train_ctrl.position.z
		marek.global_position = Vector3(0.0, 0.36, tz - 1.8)
		lena.global_position = Vector3(-0.55, 0.36, tz + 1.2)
		zombie_passenger.global_position = Vector3(0.0, 0.36, tz + 6.6)
		zombie_worker_1.visible = true
		zombie_worker_1.global_position = Vector3(0.0, 0.36, tz - 5.6)
		zombie_worker_1.set_trapped(true)
		zombie_worker_2.visible = true
		zombie_worker_2.set_ai_active(true)
		zombie_worker_2.global_position = Vector3(2.55, 0.0, tz - 4.0)
		if cart_bc != null:
			cart_bc.is_locked = false
			cart_bc.is_pushable = true
			cart_bc.set_target_slot(Vector3(0.0, 0.35, tz - 3.0), _scene_stage == 8)
	if _scene_stage >= 9:
		_cab_door_locked = true
		if door_cab_ctrl:
			door_cab_ctrl.set_open(false, 0.0, 0.0)
		if cart_bc != null:
			cart_barricade.global_position = Vector3(0.0, 0.35, train_ctrl.position.z - 3.0)
			cart_bc.is_locked = true
			cart_bc.is_pushable = false
			cart_bc.set_target_slot(Vector3(0.0, 0.35, train_ctrl.position.z - 3.0), false)
	if _scene_stage >= 10:
		_has_phone = true
		_phone_placed = true
		_side_door_opened = true
		_disable_pickup($TrainRig/Pickups/PhonePickup)
		if phone_placed_model != null:
			phone_placed_model.visible = true
		if phone_alarm_light != null:
			phone_alarm_light.visible = true
		if door_side_ctrl:
			door_side_ctrl.set_open(true, 88.0, 0.0)
		marek.global_position = Vector3(-2.45, 0.02, train_ctrl.position.z + 2.3)
		marek.set_on_gravel(true)
		lena.set_follow_target(marek)
	if _scene_stage >= 11:
		_has_wrench = true
		_wagon_sealed = true
		_disable_pickup($TrainRig/Pickups/WrenchPickup)
		_disable_interactable($TrainRig/RearWagon/HandbrakeMount/Interactable)
		_disable_interactable($TrainRig/CouplerMount/Interactable)
		_disable_interactable($TunnelWorld/RollZone/Interactable)
		_disable_interactable($TunnelWorld/ChockZone/Interactable)
		train_ctrl.snap_rear_wagon_sealed()
	for i: int in range(1, _scene_stage):
		objective_mgr.complete("OBJ-L01-%03d" % i)
	objective_mgr.set_active("OBJ-L01-%03d" % _scene_stage)
	GameState.current_checkpoint = "SCN-L01-%03d" % _scene_stage
	switch_mgr.refresh_roster()
	objective_mgr.refresh_all_objectives()
	GameState.change_to(GameState.State.GAMEPLAY_EGO, true)
	_update_objective_beacon()


func _disable_interactable(node: Node) -> void:
	if node is InteractableComponent:
		var ic: InteractableComponent = node as InteractableComponent
		ic.is_enabled = false
		ic.monitorable = false
		ic.monitoring = false


func _disable_pickup(node: Node) -> void:
	if node is Node3D:
		(node as Node3D).visible = false
	_disable_interactable(node.get_node_or_null("Interactable"))


func _set_prompt_key(node: Node, key: String) -> void:
	if node is InteractableComponent:
		(node as InteractableComponent).prompt_key = key


func _connect_interactable(node: Node, cb: Callable) -> void:
	if node is InteractableComponent:
		(node as InteractableComponent).interacted.connect(cb)


func _process(delta: float) -> void:
	if emergency_lights_root:
		var reduce: bool = bool(Settings.get_value("flicker_reduce", false))
		_flicker_t += delta
		var wave: float = 1.0 if reduce else (0.78 + 0.22 * sin(_flicker_t * 11.0) * cos(_flicker_t * 4.3))
		for c: Node in emergency_lights_root.get_children():
			if c is OmniLight3D:
				(c as OmniLight3D).light_energy = 1.85 * wave

	if _phone_placed and phone_alarm_light:
		_phone_pulse_t += delta * 9.0
		phone_alarm_light.light_energy = 1.8 + 1.4 * absf(sin(_phone_pulse_t))

	if _scene_stage >= 4 and _scene_stage <= 9:
		_bang_timer -= delta
		if _bang_timer <= 0.0:
			_bang_timer = randf_range(3.2, 5.5)
			var rattle_rear: bool = randf() > 0.45
			var pos: Vector3 = ($TrainRig/DoorRear as Node3D).global_position if rattle_rear else ($TrainRig/DoorCab as Node3D).global_position
			AudioManager.play_sfx_3d("sfx_zombie_bang_door", pos, -5.0)
			if rattle_rear and door_rear_ctrl != null and _rear_door_closed_locked:
				door_rear_ctrl.play_rattle()
			elif (not rattle_rear) and door_cab_ctrl != null and _cab_door_locked:
				door_cab_ctrl.play_rattle()

	# Throttled live HUD compass, minimap & 3D objective beacon sync (every 0.15s)
	_hud_sync_t += delta
	if _hud_sync_t >= 0.15:
		_hud_sync_t = 0.0
		_sync_hud_navigation()


func _get_ui_windows() -> UIWindows:
	var ui_mgr: UIManager = get_node_or_null("/root/Main/UIManager") as UIManager
	if ui_mgr == null:
		ui_mgr = get_node_or_null("UIManager") as UIManager
	if ui_mgr == null and get_tree().current_scene != null:
		ui_mgr = get_tree().current_scene.get_node_or_null("UIManager") as UIManager
	if ui_mgr != null and ui_mgr.has_method("get_windows_builder"):
		return ui_mgr.get_windows_builder()
	return null


func _compute_area_key(p: Vector3) -> String:
	if p.z > 165.0:
		return "area_viaduct"
	if p.z > 65.0:
		return "area_valley_town"
	if p.z > 18.0:
		return "area_forest_approach"
	if p.z < -39.0:
		return "area_shaft"
	var rel_z: float = p.z - train_ctrl.position.z
	if absf(p.x) < 1.85:
		if rel_z < -3.8 and rel_z > -8.3:
			return "area_cab"
		if rel_z >= -3.8 and rel_z <= 4.6:
			return "area_wagon1"
		if rel_z > 4.6 and rel_z <= 13.2:
			return "area_wagon2"
	return "area_tunnel"


func _get_current_goal_pos() -> Vector3:
	var tz: float = train_ctrl.position.z
	match _scene_stage:
		1:
			if not _has_flashlight:
				return ($TrainRig/Pickups/FlashlightPickup as Node3D).global_position
			return ($TrainRig/Pickups/SquareKeyPickup as Node3D).global_position
		2:
			return lena.global_position + Vector3(0.0, 1.35, 0.0)
		3:
			return ($TrainRig/DoorRear as Node3D).global_position + Vector3(0.45, 1.2, 0.0)
		4:
			return Vector3(0.0, 1.0, tz + 3.75)
		5, 6:
			return ($TrainRig/RadioPanel as Node3D).global_position
		7:
			return ($TrainRig/ThrottleLever as Node3D).global_position
		8:
			return Vector3(0.0, 1.0, tz - 3.0)
		9:
			if not _has_phone:
				return ($TrainRig/Pickups/PhonePickup as Node3D).global_position
			if not _phone_placed:
				return ($TrainRig/PhoneDropZone as Node3D).global_position
			return ($TrainRig/DoorSide as Node3D).global_position + Vector3(0.0, 1.1, 0.0)
		10:
			if not train_ctrl.handbrake_released:
				return ($TrainRig/RearWagon/HandbrakeMount as Node3D).global_position
			if not _has_wrench:
				return ($TrainRig/Pickups/WrenchPickup as Node3D).global_position
			if not train_ctrl.coupler_opened:
				return ($TrainRig/CouplerMount as Node3D).global_position
			if not train_ctrl.switch_set_to_siding:
				return ($TunnelWorld/SwitchLever as Node3D).global_position + Vector3(0.0, 0.9, 0.0)
			if not train_ctrl.wagon_rolled:
				return ($TunnelWorld/RollZone as Node3D).global_position
			return ($TunnelWorld/ChockZone as Node3D).global_position + Vector3(0.0, 0.5, 0.0)
		11:
			if not elias.visible:
				return ($TunnelWorld/MaintenanceGrate as Node3D).global_position + Vector3(0.8, 1.2, 0.0)
			return elias.global_position + Vector3(0.0, 1.4, 0.0)
	return marek.global_position


func _update_objective_beacon() -> void:
	var win: UIWindows = _get_ui_windows()
	if win == null:
		return
	if GameState.current_state == GameState.State.CUTSCENE:
		win.clear_objective_beacon()
		return
	var goal_pos: Vector3 = _get_current_goal_pos()
	win.set_objective_beacon(goal_pos, tr("obj_l01_%03d" % clampi(_scene_stage, 1, 11)))


func _sync_hud_navigation() -> void:
	var win: UIWindows = _get_ui_windows()
	if win == null:
		return
	var active_actor: CharacterController = marek
	if is_instance_valid(perspective_rig) and is_instance_valid(perspective_rig.active_character):
		active_actor = perspective_rig.active_character
	var goal_pos: Vector3 = _get_current_goal_pos()
	var z_list: Array = []
	for z: ZombieController in [zombie_passenger, zombie_worker_1, zombie_worker_2]:
		if is_instance_valid(z) and z.visible:
			z_list.append(z.global_position)
	var area_k: String = _compute_area_key(active_actor.global_position)
	win.update_live_map(
		active_actor.global_position,
		active_actor.rotation.y,
		lena.global_position,
		train_ctrl.position.z,
		z_list,
		goal_pos,
		area_k
	)
	if GameState.current_state == GameState.State.GAMEPLAY_EGO or GameState.current_state == GameState.State.GAMEPLAY_BIRD:
		win.set_objective_beacon(goal_pos, tr("obj_l01_%03d" % clampi(_scene_stage, 1, 11)))
	else:
		win.clear_objective_beacon()


func _tween_intro_train(from_z: float, to_z: float, dur: float, reset_pos: bool = false) -> void:
	if intro_ext_train == null:
		return
	intro_ext_train.visible = true
	if _intro_train_tween != null and _intro_train_tween.is_valid():
		_intro_train_tween.kill()
	if reset_pos:
		intro_ext_train.position = Vector3(0.0, 0.0, from_z)
	_intro_train_tween = create_tween()
	_intro_train_tween.tween_property(intro_ext_train, "position:z", to_z, dur)


func _on_world_action(action_name: String, _params: Dictionary) -> void:
	match action_name:
		"exterior_train_ready_bridge":
			if intro_ext_train:
				intro_ext_train.visible = true
				intro_ext_train.position = Vector3(0.0, 0.0, 298.0)
		"exterior_train_bridge":
			_tween_intro_train(298.0, 224.0, 6.5, true)
		"exterior_train_leave_bridge":
			_tween_intro_train(224.0, 152.0, 5.5, false)
		"exterior_train_approach_forest":
			_tween_intro_train(152.0, 62.0, 5.5, false)
		"exterior_train_enter_tunnel":
			_tween_intro_train(62.0, 10.0, 4.5, false)
			if brake_sparks:
				brake_sparks.emitting = true
		"train_stop_tunnel":
			if brake_sparks:
				brake_sparks.emitting = true
		"exterior_train_hide":
			if _intro_train_tween != null and _intro_train_tween.is_valid():
				_intro_train_tween.kill()
			if intro_ext_train:
				intro_ext_train.visible = false
			_dim_ambient_for_tunnel()
		"trigger_city_explosion":
			if city_explosion_vfx != null:
				city_explosion_vfx.trigger_explosion()
		"emergency_lights_on":
			if emergency_lights_root:
				emergency_lights_root.visible = true
		"opening_done":
			AudioManager.set_ambience("amb_rain_heavy", false)
			AudioManager.set_ambience("amb_rain_light", true, -7.0)
			AudioManager.set_ambience("amb_tunnel_drips", true, -3.0)
		"radio_fragment_heard":
			_radio_phase = 2
			objective_mgr.complete("OBJ-L01-005")
			objective_mgr.set_active("OBJ-L01-006")
			_scene_stage = 6
			_save_checkpoint("SCN-L01-006")
			EventBus.world_action_hint.emit(tr("prompt_radio"))
		"time_skip_wait":
			if emergency_lights_root:
				emergency_lights_root.visible = true
		"enable_throttle":
			objective_mgr.complete("OBJ-L01-006")
			objective_mgr.set_active("OBJ-L01-007")
			_scene_stage = 7
			var ti: InteractableComponent = $TrainRig/ThrottleLever/Interactable as InteractableComponent
			if ti:
				ti.blocked_reason_key = ""
		"reveal_track_workers":
			zombie_worker_1.visible = true
			zombie_worker_2.visible = true
		"retreat_after_workers":
			# Place Marek safely back in passenger car 1 while Worker 1 bangs inside cab
			var train_z: float = train_ctrl.position.z
			marek.global_position = Vector3(0.0, 0.36, train_z - 1.8)
			marek.set_flashlight_dropped(false)
			if dropped_flashlight_light:
				dropped_flashlight_light.visible = true
			zombie_worker_1.global_position = Vector3(0.0, 0.36, train_z - 5.6)
			zombie_worker_1.set_trapped(true)
			zombie_worker_2.visible = true
			zombie_worker_2.set_ai_active(true)
			zombie_worker_2.global_position = Vector3(2.55, 0.0, train_z - 4.0)
			zombie_worker_2.patrol_points = [
				Vector3(2.55, 0.0, train_z - 5.0),
				Vector3(2.55, 0.0, train_z + 4.0),
				Vector3(2.55, 0.0, train_z - 11.0),
			]
			var cart_bc: BarricadeComponent = cart_barricade.get_node_or_null("BarricadeComponent") as BarricadeComponent
			if cart_bc:
				cart_bc.is_locked = false
				cart_bc.is_pushable = true
				cart_bc.set_target_slot(Vector3(0.0, 0.35, train_z - 3.0), true)
			objective_mgr.complete("OBJ-L01-007")
			objective_mgr.set_active("OBJ-L01-008")
			_scene_stage = 8
			_save_checkpoint("SCN-L01-008")


func _on_cutscene_finished(cutscene_id: String, _skipped: bool) -> void:
	match cutscene_id:
		"SCN-L01-001":
			if intro_ext_train:
				intro_ext_train.visible = false
			EventBus.tutorial_triggered.emit("move", "tut_move")
			_update_objective_beacon()
		"SCN-L01-011":
			EventBus.level_complete_requested.emit({
				"level_id": "level_01",
				"time_sec": GameState.play_time_sec,
				"rescued": "Marek Dorn, Lena Hart, Elias Voss",
				"fended": GameState.attacks_fended,
			})


func _save_checkpoint(cp_id: String) -> void:
	GameState.current_checkpoint = cp_id
	SaveSystem.save_game("autosave", {"stage": _scene_stage})


# --- Scene 1.1: Pickups, Aisle Props & Lena ---

func _on_pickup_flashlight(_actor: Node) -> void:
	_has_flashlight = true
	_disable_pickup($TrainRig/Pickups/FlashlightPickup)
	marek.grant_flashlight(true)
	AudioManager.play_sfx("sfx_flashlight_click", -2.0)
	_check_cab_ready()


func _on_pickup_key(_actor: Node) -> void:
	_has_square_key = true
	_disable_pickup($TrainRig/Pickups/SquareKeyPickup)
	marek.inventory.add_item("square_key", 1)
	AudioManager.play_sfx("sfx_door_lock", -2.0)
	_check_cab_ready()


func _check_cab_ready() -> void:
	if _has_flashlight and _has_square_key:
		objective_mgr.complete("OBJ-L01-001")
		objective_mgr.set_active("OBJ-L01-002")
		_scene_stage = 2
		EventBus.tutorial_triggered.emit("push", "tut_push")
		_save_checkpoint("SCN-L01-002")
		_update_objective_beacon()


func _on_push_aisle_prop(actor: Node) -> void:
	var n: Node3D = actor as Node3D
	if n == null:
		return
	for prop: CharacterBody3D in [suitcase_a, stroller_prop]:
		if is_instance_valid(prop) and prop.global_position.distance_to(n.global_position) < 2.4:
			var bc: BarricadeComponent = prop.get_node_or_null("BarricadeComponent") as BarricadeComponent
			if bc:
				bc.try_move_by(Vector3(0.65 if prop.position.x >= 0.0 else -0.65, 0.0, 0.0))
				AudioManager.play_sfx_3d("sfx_push_heavy", prop.global_position, -3.0)
				EventBus.tutorial_completed.emit("push")


func _on_talk_lena(_actor: Node) -> void:
	if not _lena_talked:
		_lena_talked = true
		GameState.change_to(GameState.State.DIALOGUE)
		EventBus.dialogue_requested.emit("lena", "l01_scn02_l1", [
			{"label_key": "btn_ok", "callback": _on_lena_dlg_step2}
		])
	elif _scene_stage == 8 or _scene_stage == 9:
		GameState.change_to(GameState.State.DIALOGUE)
		EventBus.dialogue_requested.emit("lena", "l01_scn08_l1", [
			{"label_key": "btn_ok", "callback": _on_lena_scn8_reply}
		])


func _on_lena_dlg_step2() -> void:
	GameState.change_to(GameState.State.DIALOGUE)
	EventBus.dialogue_requested.emit("marek", "l01_scn02_m2", [
		{"label_key": "btn_ok", "callback": _on_lena_dlg_step3}
	])


func _on_lena_dlg_step3() -> void:
	GameState.change_to(GameState.State.DIALOGUE)
	EventBus.dialogue_requested.emit("lena", "l01_scn02_l3", [
		{"label_key": "btn_ok", "callback": _on_lena_dlg_done}
	])


func _on_lena_dlg_done() -> void:
	GameState.change_to(GameState.State.GAMEPLAY_EGO)
	objective_mgr.complete("OBJ-L01-002")
	objective_mgr.set_active("OBJ-L01-003")
	_scene_stage = 3
	_save_checkpoint("SCN-L01-003")
	_update_objective_beacon()


func _on_lena_scn8_reply() -> void:
	GameState.change_to(GameState.State.DIALOGUE)
	EventBus.dialogue_requested.emit("marek", "l01_scn08_m1", [
		{"label_key": "btn_ok", "callback": _on_dlg_resume_ego}
	])


func _on_dlg_resume_ego() -> void:
	GameState.change_to(GameState.State.GAMEPLAY_EGO)


# --- Scene 1.2 & 1.3: Dark Rear Wagon Walk-in, Ambush, Non-lethal Defend & Luggage Cart Barricade ---

func _on_door_rear(_actor: Node) -> void:
	if not _has_square_key:
		EventBus.world_action_hint.emit(tr("err_no_key"))
		return
	if not _rear_door_opened and _scene_stage == 3:
		_rear_door_opened = true
		if door_rear_ctrl != null:
			door_rear_ctrl.set_open(true, 82.0, 0.45)
		else:
			door_rear_hinge.rotation.y = deg_to_rad(82.0)
		AudioManager.play_sfx_3d("sfx_door_open", door_rear_hinge.global_position)
		EventBus.world_action_hint.emit(tr("l01_scn03_m1"))
	elif _scene_stage == 4 and not _rear_door_closed_locked:
		# Anti-self-trap guard: Marek must retreat back into Car 1 before locking DoorRear!
		if marek.global_position.z > train_ctrl.position.z + 4.35:
			EventBus.world_action_hint.emit(tr("err_retreat_first"))
			return
		if door_rear_ctrl != null:
			door_rear_ctrl.set_open(false, 0.0, 0.35)
		else:
			door_rear_hinge.rotation.y = 0.0
		_rear_door_closed_locked = true
		zombie_passenger.set_trapped(true)
		zombie_passenger.global_position = Vector3(0.0, 0.36, train_ctrl.position.z + 6.6)
		AudioManager.play_sfx_3d("sfx_door_lock", door_rear_hinge.global_position)
		EventBus.tutorial_triggered.emit("perspective", "tut_bird_cutaway")
		EventBus.world_action_hint.emit(tr("l01_scn04_m1"))
		var cart_bc: BarricadeComponent = cart_barricade.get_node_or_null("BarricadeComponent") as BarricadeComponent
		if cart_bc != null:
			cart_bc.set_target_slot(Vector3(0.0, 0.35, train_ctrl.position.z + 3.75), true)


func _on_dark_wagon_entered(body: Node) -> void:
	if _ambush_triggered or body != marek:
		return
	_ambush_triggered = true
	AudioManager.play_music("mus_stinger_dark_car", 0.2, false)
	AudioManager.play_sfx_3d("sfx_zombie_snarl", zombie_passenger.global_position, 2.0)
	zombie_passenger.set_ai_active(true)
	zombie_passenger.target_actor = marek
	zombie_passenger.state = ZombieController.ZState.CHASE
	objective_mgr.complete("OBJ-L01-003")
	objective_mgr.set_active("OBJ-L01-004")
	var cart_bc: BarricadeComponent = cart_barricade.get_node_or_null("BarricadeComponent") as BarricadeComponent
	if cart_bc != null:
		cart_bc.set_target_slot(Vector3(0.0, 0.35, train_ctrl.position.z + 3.75), true)
	EventBus.tutorial_triggered.emit("defend", "tut_defend")
	EventBus.world_action_hint.emit(tr("l01_scn03_m3"))
	_scene_stage = 4
	_update_objective_beacon()


func _on_cart_interact(_actor: Node) -> void:
	var cart_bc: BarricadeComponent = cart_barricade.get_node_or_null("BarricadeComponent") as BarricadeComponent
	if cart_bc == null:
		return
	if _scene_stage == 4:
		if marek.global_position.z > train_ctrl.position.z + 4.35:
			EventBus.world_action_hint.emit(tr("err_retreat_first"))
			return
		var slot: Vector3 = Vector3(0.0, 0.35, train_ctrl.position.z + 3.75)
		cart_bc.lock_at_position(slot)
		AudioManager.play_sfx_3d("sfx_cart_roll", slot, 0.0)
	elif _scene_stage == 8:
		var slot: Vector3 = Vector3(0.0, 0.35, train_ctrl.position.z - 3.0)
		cart_bc.lock_at_position(slot)
		AudioManager.play_sfx_3d("sfx_cart_roll", slot, 0.0)
	else:
		AudioManager.play_sfx_3d("sfx_cart_roll", cart_barricade.global_position, -4.0)


func _on_cart_placed_in_slot(_slot_id: String) -> void:
	if _scene_stage == 4:
		_rear_door_closed_locked = true
		if door_rear_ctrl != null:
			door_rear_ctrl.set_open(false, 0.0, 0.35)
		else:
			door_rear_hinge.rotation.y = 0.0
		if lena_suitcase_stack != null:
			lena_suitcase_stack.visible = true
		lena.global_position = Vector3(-0.65, 0.36, train_ctrl.position.z + 2.85)
		zombie_passenger.set_trapped(true)
		zombie_passenger.global_position = Vector3(0.0, 0.36, train_ctrl.position.z + 6.6)
		_radio_phase = 1
		objective_mgr.complete("OBJ-L01-004")
		objective_mgr.set_active("OBJ-L01-005")
		_scene_stage = 5
		AudioManager.play_music("mus_tension_train", 1.2, true)
		EventBus.world_action_hint.emit(tr("l01_scn04_l1"))
		_save_checkpoint("SCN-L01-005")
		_update_objective_beacon()
	elif _scene_stage == 8:
		_cab_door_locked = true
		if door_cab_ctrl != null:
			door_cab_ctrl.set_open(false, 0.0, 0.35)
		else:
			door_cab_hinge.rotation.y = 0.0
		objective_mgr.complete("OBJ-L01-008")
		objective_mgr.set_active("OBJ-L01-009")
		_scene_stage = 9
		EventBus.tutorial_triggered.emit("stealth", "tut_stealth")
		_save_checkpoint("SCN-L01-009")
		_update_objective_beacon()


# --- Scene 1.4, 1.5, 1.6: Radio, Waiting, Slow Drive ---

func _on_use_radio(_actor: Node) -> void:
	if _radio_phase == 1:
		cutscene_player.play_cutscene("SCN-L01-005")
	elif _radio_phase == 2:
		cutscene_player.play_cutscene("SCN-L01-006")
	else:
		AudioManager.play_sfx("sfx_radio_static", -4.0)


func _on_pull_throttle(_actor: Node) -> void:
	if _radio_phase < 2 or _scene_stage < 7:
		EventBus.world_action_hint.emit(tr("err_wait_radio"))
		return
	train_ctrl.start_slow_drive()


func _on_train_arrived_workers() -> void:
	cutscene_player.play_cutscene("SCN-L01-007")


func _on_door_cab(_actor: Node) -> void:
	if _scene_stage == 8 and not _cab_door_locked:
		# Close the cab door safely, then remind player to push the luggage cart against it (no skipping barricade!)
		if door_cab_ctrl != null:
			door_cab_ctrl.set_open(false, 0.0, 0.35)
		else:
			door_cab_hinge.rotation.y = 0.0
		AudioManager.play_sfx_3d("sfx_door_lock", door_cab_hinge.global_position)
		EventBus.world_action_hint.emit(tr("prompt_push_cart"))
	elif not _cab_door_locked:
		var should_open: bool = absf(door_cab_hinge.rotation.y) < 0.2
		if door_cab_ctrl != null:
			door_cab_ctrl.set_open(should_open, 78.0, 0.4)
		else:
			door_cab_hinge.rotation.y = deg_to_rad(78.0) if should_open else 0.0
		AudioManager.play_sfx_3d("sfx_door_open", door_cab_hinge.global_position)
	else:
		EventBus.world_action_hint.emit(tr("err_door_blocked"))


# --- Scene 1.8 & 1.9: Phone Decoy & Side Exit ---

func _on_pickup_phone(_actor: Node) -> void:
	_has_phone = true
	_disable_pickup($TrainRig/Pickups/PhonePickup)
	marek.inventory.add_item("phone", 1)
	AudioManager.play_ui("ui_confirm")
	_update_objective_beacon()


func _on_place_phone(_actor: Node) -> void:
	if not _has_phone:
		EventBus.world_action_hint.emit(tr("prompt_pickup_phone"))
		return
	_phone_placed = true
	if phone_placed_model:
		phone_placed_model.visible = true
	if phone_alarm_light:
		phone_alarm_light.visible = true
	var pos: Vector3 = ($TrainRig/PhoneDropZone as Node3D).global_position
	AudioManager.play_sfx_3d("sfx_phone_alarm", pos, 2.0, 1.0, 42.0)
	EventBus.noise_made.emit(pos, 28.0, "phone_alarm")
	zombie_worker_2.lure_to(Vector3(2.6, 0.0, pos.z + 1.5))
	EventBus.world_action_hint.emit(tr("l01_scn08_m3"))
	_update_objective_beacon()


func _on_door_side(_actor: Node) -> void:
	if not _phone_placed and _scene_stage == 9:
		EventBus.world_action_hint.emit(tr("tut_stealth"))
		return
	if _side_door_opened:
		return
	_side_door_opened = true
	# Swing outward (+88 deg) into tunnel clearance rather than inward into aisle!
	if door_side_ctrl != null:
		door_side_ctrl.set_open(true, 88.0, 0.45)
	else:
		door_side_hinge.rotation.y = deg_to_rad(88.0)
	AudioManager.play_sfx_3d("sfx_door_open", door_side_hinge.global_position, -4.0)
	marek.set_on_gravel(true)
	lena.set_follow_target(marek)
	objective_mgr.complete("OBJ-L01-009")
	objective_mgr.set_active("OBJ-L01-010")
	_scene_stage = 10
	EventBus.tutorial_triggered.emit("puzzle", "tut_puzzle")
	_save_checkpoint("SCN-L01-010")
	_update_objective_beacon()


# --- Scene 1.10: Physically Coherent 5-Step Rear-Wagon Puzzle ---

func _on_pickup_wrench(_actor: Node) -> void:
	_has_wrench = true
	_disable_pickup($TrainRig/Pickups/WrenchPickup)
	marek.inventory.add_item("wrench", 1)
	AudioManager.play_sfx("sfx_coupler_open", -6.0)
	_update_objective_beacon()


func _on_handbrake(_actor: Node) -> void:
	if train_ctrl.handbrake_released:
		return
	train_ctrl.release_handbrake()
	_disable_interactable($TrainRig/RearWagon/HandbrakeMount/Interactable)
	EventBus.world_action_hint.emit(tr("puzzle_step_1"))
	_update_objective_beacon()


func _on_coupler(_actor: Node) -> void:
	if train_ctrl.coupler_opened:
		return
	if not train_ctrl.handbrake_released:
		EventBus.world_action_hint.emit(tr("err_need_brake"))
		return
	if not _has_wrench:
		EventBus.world_action_hint.emit(tr("err_no_tool"))
		return
	train_ctrl.open_coupler()
	_disable_interactable($TrainRig/CouplerMount/Interactable)
	EventBus.world_action_hint.emit(tr("puzzle_step_2"))
	_update_objective_beacon()


func _on_switch(_actor: Node) -> void:
	var flipped: bool = train_ctrl.flip_switch()
	if flipped or train_ctrl.switch_set_to_siding:
		EventBus.world_action_hint.emit(tr("puzzle_step_3"))
	_update_objective_beacon()


func _on_roll_wagon(_actor: Node) -> void:
	if train_ctrl.wagon_rolled:
		return
	if not train_ctrl.handbrake_released:
		EventBus.world_action_hint.emit(tr("err_need_brake"))
		return
	if not train_ctrl.coupler_opened:
		EventBus.world_action_hint.emit(tr("err_need_coupler"))
		return
	if not train_ctrl.switch_set_to_siding:
		EventBus.world_action_hint.emit(tr("err_need_switch"))
		return
	train_ctrl.start_wagon_roll()
	_disable_interactable($TunnelWorld/RollZone/Interactable)
	EventBus.world_action_hint.emit(tr("puzzle_step_4"))
	_update_objective_beacon()


func _on_place_chocks(_actor: Node) -> void:
	if train_ctrl.chocks_placed:
		return
	if not train_ctrl.handbrake_released or not train_ctrl.coupler_opened or not train_ctrl.switch_set_to_siding or not train_ctrl.wagon_rolled:
		EventBus.world_action_hint.emit(tr("err_need_wagon"))
		return
	train_ctrl.place_chocks()
	_disable_interactable($TunnelWorld/ChockZone/Interactable)
	EventBus.world_action_hint.emit(tr("puzzle_step_5"))


func _on_wagon_sealed() -> void:
	_wagon_sealed = true
	objective_mgr.complete("OBJ-L01-010")
	objective_mgr.set_active("OBJ-L01-011")
	_scene_stage = 11
	EventBus.world_action_hint.emit(tr("l01_scn09_m2"))
	_save_checkpoint("SCN-L01-011")
	_update_objective_beacon()


# --- Scene 1.11: Grate & Elias Voss (Soldier) ---

func _on_open_grate(_actor: Node) -> void:
	if not _wagon_sealed:
		EventBus.world_action_hint.emit(tr("err_grate_danger"))
		return
	var tw: Tween = create_tween()
	tw.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tw.tween_property(grate_hinge, "rotation:y", deg_to_rad(95.0), 0.55)
	AudioManager.play_sfx_3d("sfx_grate_open", grate_hinge.global_position, 1.0)
	elias.visible = true
	if not _elias_registered:
		_elias_registered = true
		switch_mgr.register_character(elias)
	_update_objective_beacon()


func _on_talk_elias(_actor: Node) -> void:
	GameState.change_to(GameState.State.DIALOGUE)
	EventBus.dialogue_requested.emit("elias", "l01_scn10_s1", [
		{"label_key": "btn_ok", "callback": _on_elias_dlg_step2}
	])


func _on_elias_dlg_step2() -> void:
	GameState.change_to(GameState.State.DIALOGUE)
	EventBus.dialogue_requested.emit("elias", "l01_scn10_s2", [
		{"label_key": "btn_ok", "callback": _on_elias_dlg_done}
	])


func _on_elias_dlg_done() -> void:
	objective_mgr.complete("OBJ-L01-011")
	cutscene_player.play_cutscene("SCN-L01-011")
