extends Node3D
## Complete Level 1 orchestrator: "Der Zug im Tunnel" (SCN-L01-001 to SCN-L01-011).
## Follows the revised Level 1 canon: only Marek & Lena in the train, Elias in the shaft.
## Non-lethal containment: zombies are staggered/trapped/distracted, never killed.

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
@onready var door_rear_hinge: Node3D = $TrainRig/DoorRear/Hinge
@onready var door_cab_hinge: Node3D = $TrainRig/DoorCab/Hinge
@onready var door_side_hinge: Node3D = $TrainRig/DoorSide/Hinge
@onready var grate_hinge: Node3D = $TunnelWorld/MaintenanceGrate/Hinge
@onready var intro_ext_train: Node3D = $TunnelWorld/IntroExteriorTrain
@onready var dropped_flashlight_light: SpotLight3D = $TrainRig/DroppedFlashlightLight
@onready var phone_alarm_light: OmniLight3D = $TrainRig/PhoneDropZone/AlarmLight
@onready var phone_placed_model: Node3D = $TrainRig/PhoneDropZone/PlacedPhoneModel
@onready var explosion_light: OmniLight3D = $Effects/ExplosionLight
@onready var explosion_particles: GPUParticles3D = $Effects/ExplosionParticles
@onready var brake_sparks: GPUParticles3D = $TrainRig/BrakeSparks
@onready var nav_region: NavigationRegion3D = $NavigationRegion3D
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
var _radio_phase: int = 0
var _flicker_t: float = 0.0
var _bang_timer: float = 3.5
var _scene_stage: int = 1
var _phone_pulse_t: float = 0.0


func _ready() -> void:
	GameState.current_level_id = "level_01"
	GameState.current_checkpoint = "SCN-L01-001"
	if nav_region and nav_region.navigation_mesh:
		call_deferred("_bake_nav")

	# Register characters
	switch_mgr.perspective_rig = perspective_rig
	switch_mgr.add_to_group("character_switch")
	perspective_rig.add_to_group("perspective_rig")
	marek.is_player_controlled = true
	lena.is_player_controlled = false
	elias.is_player_controlled = false
	switch_mgr.register_character(marek)
	switch_mgr.register_character(lena)
	switch_mgr.register_character(elias)
	perspective_rig.set_active_character(marek)

	# Keep all train occupants & movable train props synced when the train drives in Scene 1.6!
	train_ctrl.set_riders([marek, lena, zombie_passenger, cart_barricade, suitcase_a, stroller_prop])

	# DoorCab starts OPEN so Marek walks freely into passenger car 1 in Scene 1.1
	door_cab_hinge.rotation.y = deg_to_rad(78.0)

	# Register all 11 objectives (SCN-L01-001..011)
	var obj_keys := [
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
	for i in range(obj_keys.size()):
		objective_mgr.register_objective(obj_keys[i][0], obj_keys[i][1], i == 0)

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

	# Barricade snap listener (starts targeted at DoorRear)
	var cart_bc := cart_barricade.get_node_or_null("BarricadeComponent") as BarricadeComponent
	if cart_bc:
		cart_bc.barricade_id = "luggage_cart"
		cart_bc.target_slot_pos = Vector3(0.0, 0.35, 3.65)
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

	call_deferred("_start_opening")


func _bake_nav() -> void:
	if nav_region and nav_region.navigation_mesh:
		nav_region.bake_navigation_mesh(false)


func _start_opening() -> void:
	cutscene_player.play_cutscene("SCN-L01-001")


func _connect_interactable(node: Node, cb: Callable) -> void:
	if node is InteractableComponent:
		(node as InteractableComponent).interacted.connect(cb)


func _process(delta: float) -> void:
	if emergency_lights_root:
		var reduce := bool(Settings.get_value("flicker_reduce", false))
		_flicker_t += delta
		var wave := 1.0 if reduce else (0.78 + 0.22 * sin(_flicker_t * 11.0) * cos(_flicker_t * 4.3))
		for c in emergency_lights_root.get_children():
			if c is OmniLight3D:
				(c as OmniLight3D).light_energy = 1.75 * wave

	if _phone_placed and phone_alarm_light:
		_phone_pulse_t += delta * 9.0
		phone_alarm_light.light_energy = 1.8 + 1.4 * absf(sin(_phone_pulse_t))

	if _scene_stage >= 4 and _scene_stage <= 9:
		_bang_timer -= delta
		if _bang_timer <= 0.0:
			_bang_timer = randf_range(3.2, 5.5)
			var pos: Vector3 = ($TrainRig/DoorRear as Node3D).global_position if randf() > 0.45 else ($TrainRig/DoorCab as Node3D).global_position
			AudioManager.play_sfx_3d("sfx_zombie_bang_door", pos, -5.0)


func _on_world_action(action_name: String, _params: Dictionary) -> void:
	match action_name:
		"exterior_train_start":
			if intro_ext_train:
				intro_ext_train.visible = true
				intro_ext_train.position = Vector3(0.0, 0.0, 44.0)
				var tw := create_tween()
				tw.tween_property(intro_ext_train, "position:z", 12.0, 6.2)
		"exterior_train_enter_tunnel":
			if brake_sparks:
				brake_sparks.emitting = true
		"exterior_train_hide":
			if intro_ext_train:
				intro_ext_train.visible = false
		"trigger_city_explosion":
			if explosion_particles:
				explosion_particles.emitting = true
			if explosion_light:
				explosion_light.light_energy = 18.0
				var tw := create_tween()
				tw.tween_property(explosion_light, "light_energy", 0.0, 3.0)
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
			_save_checkpoint("SCN-L01-006")
		"enable_throttle":
			objective_mgr.complete("OBJ-L01-006")
			objective_mgr.set_active("OBJ-L01-007")
			var ti := $TrainRig/ThrottleLever/Interactable as InteractableComponent
			if ti:
				ti.blocked_reason_key = ""
		"reveal_track_workers":
			zombie_worker_1.visible = true
			zombie_worker_2.visible = true
		"retreat_after_workers":
			# Place Marek safely back in passenger car 1 while Worker 1 bangs inside cab
			var train_z := train_ctrl.position.z
			marek.global_position = Vector3(0.0, 0.36, train_z - 3.6)
			marek.set_flashlight_dropped(false)  # Spare/recovered heavy flashlight remains usable
			if dropped_flashlight_light:
				dropped_flashlight_light.visible = true
			zombie_worker_1.global_position = Vector3(0.0, 0.36, train_z - 7.8)
			zombie_worker_1.set_trapped(true)
			zombie_worker_2.visible = true
			zombie_worker_2.set_ai_active(true)
			zombie_worker_2.global_position = Vector3(2.55, 0.0, train_z - 6.0)
			zombie_worker_2.patrol_points = [
				Vector3(2.55, 0.0, train_z - 7.0),
				Vector3(2.55, 0.0, train_z + 2.5),
				Vector3(2.55, 0.0, train_z - 12.0),
			]
			var cart_bc := cart_barricade.get_node_or_null("BarricadeComponent") as BarricadeComponent
			if cart_bc:
				cart_bc.is_locked = false
				cart_bc.is_pushable = true
				cart_bc.target_slot_pos = Vector3(0.0, 0.35, train_z - 5.7)
			objective_mgr.complete("OBJ-L01-007")
			objective_mgr.set_active("OBJ-L01-008")
			_scene_stage = 8
			_save_checkpoint("SCN-L01-008")


func _on_cutscene_finished(cutscene_id: String, _skipped: bool) -> void:
	match cutscene_id:
		"SCN-L01-001":
			EventBus.tutorial_triggered.emit("move", "tut_move")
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
	$TrainRig/Pickups/FlashlightPickup.visible = false
	marek.grant_flashlight(true)
	AudioManager.play_sfx("sfx_flashlight_click", -2.0)
	_check_cab_ready()


func _on_pickup_key(_actor: Node) -> void:
	_has_square_key = true
	$TrainRig/Pickups/SquareKeyPickup.visible = false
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


func _on_push_aisle_prop(actor: Node) -> void:
	var n := actor as Node3D
	if n == null:
		return
	for prop in [suitcase_a, stroller_prop]:
		if is_instance_valid(prop) and prop.global_position.distance_to(n.global_position) < 2.2:
			var bc := prop.get_node_or_null("BarricadeComponent") as BarricadeComponent
			if bc:
				bc.try_move_by(Vector3(0.55 if prop.position.x >= 0.0 else -0.55, 0.0, 0.0))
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
		door_rear_hinge.rotation.y = deg_to_rad(82.0)
		AudioManager.play_sfx_3d("sfx_door_open", door_rear_hinge.global_position)
		EventBus.world_action_hint.emit(tr("l01_scn03_m1"))
	elif _scene_stage == 4 and not _rear_door_closed_locked:
		door_rear_hinge.rotation.y = 0.0
		_rear_door_closed_locked = true
		zombie_passenger.set_trapped(true)
		zombie_passenger.global_position = Vector3(0.0, 0.36, train_ctrl.position.z + 6.8)
		AudioManager.play_sfx_3d("sfx_door_lock", door_rear_hinge.global_position)
		EventBus.tutorial_triggered.emit("perspective", "tut_perspective")
		EventBus.world_action_hint.emit(tr("l01_scn04_m1"))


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
	EventBus.tutorial_triggered.emit("defend", "tut_defend")
	EventBus.world_action_hint.emit(tr("l01_scn03_m3"))
	_scene_stage = 4


func _on_cart_interact(_actor: Node) -> void:
	var cart_bc := cart_barricade.get_node_or_null("BarricadeComponent") as BarricadeComponent
	if cart_bc == null:
		return
	if _scene_stage == 4:
		var slot: Vector3 = Vector3(0.0, 0.35, train_ctrl.position.z + 3.65)
		cart_bc.lock_at_position(slot)
		AudioManager.play_sfx_3d("sfx_cart_roll", slot, 0.0)
	elif _scene_stage == 8:
		var slot: Vector3 = Vector3(0.0, 0.35, train_ctrl.position.z - 5.7)
		cart_bc.lock_at_position(slot)
		AudioManager.play_sfx_3d("sfx_cart_roll", slot, 0.0)
	else:
		AudioManager.play_sfx_3d("sfx_cart_roll", cart_barricade.global_position, -4.0)


func _on_cart_placed_in_slot(_slot_id: String) -> void:
	if _scene_stage == 4:
		_rear_door_closed_locked = true
		door_rear_hinge.rotation.y = 0.0
		zombie_passenger.set_trapped(true)
		zombie_passenger.global_position = Vector3(0.0, 0.36, train_ctrl.position.z + 6.8)
		_radio_phase = 1
		objective_mgr.complete("OBJ-L01-004")
		objective_mgr.set_active("OBJ-L01-005")
		_scene_stage = 5
		AudioManager.play_music("mus_tension_train", 1.2, true)
		EventBus.world_action_hint.emit(tr("l01_scn04_l1"))
		_save_checkpoint("SCN-L01-005")
	elif _scene_stage == 8:
		_cab_door_locked = true
		door_cab_hinge.rotation.y = 0.0
		objective_mgr.complete("OBJ-L01-008")
		objective_mgr.set_active("OBJ-L01-009")
		_scene_stage = 9
		EventBus.tutorial_triggered.emit("stealth", "tut_stealth")
		_save_checkpoint("SCN-L01-009")


# --- Scene 1.4, 1.5, 1.6: Radio, Waiting, Slow Drive ---

func _on_use_radio(_actor: Node) -> void:
	if _radio_phase == 1:
		cutscene_player.play_cutscene("SCN-L01-005")
	elif _radio_phase == 2:
		cutscene_player.play_cutscene("SCN-L01-006")
	else:
		AudioManager.play_sfx("sfx_radio_static", -4.0)


func _on_pull_throttle(_actor: Node) -> void:
	if _radio_phase < 2:
		EventBus.world_action_hint.emit(tr("err_need_brake"))
		return
	train_ctrl.start_slow_drive()


func _on_train_arrived_workers() -> void:
	cutscene_player.play_cutscene("SCN-L01-007")


func _on_door_cab(_actor: Node) -> void:
	if _scene_stage == 8 and not _cab_door_locked:
		door_cab_hinge.rotation.y = 0.0
		_cab_door_locked = true
		AudioManager.play_sfx_3d("sfx_door_lock", door_cab_hinge.global_position)
		_on_cart_placed_in_slot("cab_door")
	elif not _cab_door_locked:
		door_cab_hinge.rotation.y = deg_to_rad(78.0) if absf(door_cab_hinge.rotation.y) < 0.2 else 0.0
		AudioManager.play_sfx_3d("sfx_door_open", door_cab_hinge.global_position)
	else:
		EventBus.world_action_hint.emit(tr("err_door_blocked"))


# --- Scene 1.8 & 1.9: Phone Decoy & Side Exit ---

func _on_pickup_phone(_actor: Node) -> void:
	_has_phone = true
	$TrainRig/Pickups/PhonePickup.visible = false
	marek.inventory.add_item("phone", 1)
	AudioManager.play_ui("ui_confirm")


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


func _on_door_side(_actor: Node) -> void:
	if not _phone_placed and _scene_stage == 9:
		EventBus.world_action_hint.emit(tr("tut_stealth"))
		return
	_side_door_opened = true
	door_side_hinge.rotation.y = deg_to_rad(-88.0)
	AudioManager.play_sfx_3d("sfx_door_open", door_side_hinge.global_position, -4.0)
	marek.set_on_gravel(true)
	lena.set_follow_target(marek)
	objective_mgr.complete("OBJ-L01-009")
	objective_mgr.set_active("OBJ-L01-010")
	_scene_stage = 10
	EventBus.tutorial_triggered.emit("puzzle", "tut_puzzle")
	_save_checkpoint("SCN-L01-010")


# --- Scene 1.10: 5-Step Wagon Puzzle ---

func _on_pickup_wrench(_actor: Node) -> void:
	_has_wrench = true
	$TrainRig/Pickups/WrenchPickup.visible = false
	marek.inventory.add_item("wrench", 1)
	AudioManager.play_sfx("sfx_coupler_open", -6.0)


func _on_handbrake(_actor: Node) -> void:
	train_ctrl.release_handbrake()
	EventBus.world_action_hint.emit("1/5 ✓ Handbremse dosiert gelöst")


func _on_coupler(_actor: Node) -> void:
	if not train_ctrl.handbrake_released:
		EventBus.world_action_hint.emit(tr("err_need_brake"))
		return
	if not _has_wrench:
		EventBus.world_action_hint.emit(tr("err_no_tool"))
		return
	train_ctrl.open_coupler()
	EventBus.world_action_hint.emit("2/5 ✓ Kupplung geöffnet")


func _on_switch(_actor: Node) -> void:
	train_ctrl.flip_switch()
	EventBus.world_action_hint.emit("3/5 ✓ Weiche Richtung Seitengang gestellt")


func _on_roll_wagon(_actor: Node) -> void:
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
	EventBus.world_action_hint.emit("4/5 ✓ Waggon rollt vor den Seitengang…")


func _on_place_chocks(_actor: Node) -> void:
	if not train_ctrl.handbrake_released or not train_ctrl.coupler_opened or not train_ctrl.switch_set_to_siding:
		EventBus.world_action_hint.emit(tr("err_need_wagon"))
		return
	train_ctrl.place_chocks()


func _on_wagon_sealed() -> void:
	_wagon_sealed = true
	objective_mgr.complete("OBJ-L01-010")
	objective_mgr.set_active("OBJ-L01-011")
	_scene_stage = 11
	EventBus.world_action_hint.emit(tr("l01_scn09_m2"))
	_save_checkpoint("SCN-L01-011")


# --- Scene 1.11: Grate & Elias Voss (Soldier) ---

func _on_open_grate(_actor: Node) -> void:
	if not _wagon_sealed:
		EventBus.world_action_hint.emit(tr("err_grate_danger"))
		return
	grate_hinge.rotation.y = deg_to_rad(95.0)
	AudioManager.play_sfx_3d("sfx_grate_open", grate_hinge.global_position, 1.0)
	elias.visible = true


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
