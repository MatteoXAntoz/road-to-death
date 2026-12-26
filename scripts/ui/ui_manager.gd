class_name UIManager
extends CanvasLayer
## SYS-019 UI Window Stack & Focus Manager for all 22 windows (UI-WIN-001 to UI-WIN-022).

@export var menu_backdrop_path: NodePath

var windows: Dictionary = {}  # "UI-WIN-001" -> Control
var _stack: Array[String] = []
var _menu_backdrop: Node3D
var _builder: UIWindows
var _dialogue_history: Array[String] = []
var _active_objectives: Array[Dictionary] = []
var _roster_cache: Array = []
var _inventory_cache: Dictionary = {}
var _active_char_hp: float = 100.0
var _active_char_max_hp: float = 100.0
var _flashlight_on: bool = false
var _battery: float = 100.0
var _boot_timer: float = 0.0
var _pending_confirm_ok: Callable
var _pending_confirm_cancel: Callable
var _settings_dirty: bool = false
var _vignette_intensity: float = 0.0
var _vignette_rect: ColorRect
var _tut_hide_timer: float = 0.0


func _ready() -> void:
	layer = 10
	process_mode = Node.PROCESS_MODE_ALWAYS
	if not menu_backdrop_path.is_empty():
		_menu_backdrop = get_node_or_null(menu_backdrop_path) as Node3D

	_builder = UIWindows.new()
	_builder.name = "UIWindowsBuilder"
	add_child(_builder)
	windows = _builder.build_all_windows(self)

	# Fullscreen damage vignette overlay
	_vignette_rect = ColorRect.new()
	_vignette_rect.name = "DamageVignette"
	_vignette_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	_vignette_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var vshader := load("res://assets/vfx/damage_vignette.gdshader") as Shader
	if vshader:
		var mat := ShaderMaterial.new()
		mat.shader = vshader
		mat.set_shader_parameter("intensity", 0.0)
		_vignette_rect.material = mat
	else:
		_vignette_rect.color = Color(0.45, 0.05, 0.05, 0.0)
	add_child(_vignette_rect)
	move_child(_vignette_rect, 0)

	_connect_bus()
	show_only("UI-WIN-001")
	AudioManager.play_music("mus_logo_antos", 0.6, true)
	AudioManager.set_ambience("amb_rain_light", true, -5.0)


func _connect_bus() -> void:
	EventBus.state_changed.connect(_on_state_changed)
	EventBus.loading_progress.connect(_on_loading_progress)
	EventBus.level_loaded.connect(_on_level_loaded)
	EventBus.perspective_changed.connect(_on_perspective_changed)
	EventBus.character_roster_changed.connect(_on_character_roster_changed)
	EventBus.inventory_changed.connect(_on_inventory_changed)
	EventBus.flashlight_changed.connect(_on_flashlight_changed)
	EventBus.player_damaged.connect(_on_player_damaged)
	EventBus.player_healed.connect(_on_player_healed)
	EventBus.interact_prompt_changed.connect(_on_interact_prompt_changed)
	EventBus.objective_updated.connect(_on_objective_updated)
	EventBus.objectives_cleared.connect(_on_objectives_cleared)
	EventBus.cutscene_started.connect(_on_cutscene_started)
	EventBus.cutscene_subtitle.connect(_on_cutscene_subtitle)
	EventBus.cutscene_skip_progress.connect(_on_cutscene_skip_progress)
	EventBus.cutscene_ended.connect(_on_cutscene_ended)
	EventBus.dialogue_requested.connect(_on_dialogue_requested)
	EventBus.dialogue_closed.connect(_on_dialogue_closed)
	EventBus.tutorial_triggered.connect(_on_tutorial_triggered)
	EventBus.tutorial_completed.connect(_on_tutorial_completed)
	EventBus.bird_selection_changed.connect(_on_bird_selection_changed)
	EventBus.bird_command_error.connect(_on_bird_command_error)
	EventBus.barricade_changed.connect(_on_barricade_changed)
	EventBus.game_over_requested.connect(_on_game_over)
	EventBus.level_complete_requested.connect(_on_level_complete)
	EventBus.error_popup_requested.connect(_on_error_popup_requested)
	EventBus.confirm_requested.connect(_on_confirm_requested)
	EventBus.language_changed.connect(_on_language_changed)
	EventBus.world_action_hint.connect(_on_world_action_hint)


func _on_character_roster_changed(roster: Array) -> void:
	_roster_cache = roster
	_builder.refresh_roster(roster)


func _on_inventory_changed(items: Dictionary) -> void:
	_inventory_cache = items
	_builder.refresh_inventory(items)


func _on_flashlight_changed(on: bool, battery: float) -> void:
	_flashlight_on = on
	_battery = battery
	_builder.refresh_hud_battery(on, battery)


func _on_player_damaged(_dmg: float, _pos: Vector3, hp: float, max_hp: float) -> void:
	_active_char_hp = hp
	_active_char_max_hp = max_hp
	_vignette_intensity = clampf(0.55 + (1.0 - hp / maxf(max_hp, 1.0)) * 0.45, 0.0, 1.0)
	_builder.refresh_hud_health(hp, max_hp)


func _on_player_healed(hp: float, max_hp: float) -> void:
	_active_char_hp = hp
	_active_char_max_hp = max_hp
	_builder.refresh_hud_health(hp, max_hp)


func _on_interact_prompt_changed(prompt_key: String, blocked_key: String, vis: bool) -> void:
	_builder.set_interact_prompt(prompt_key, blocked_key, vis)


func _on_objectives_cleared() -> void:
	_active_objectives.clear()
	_builder.refresh_objectives(_active_objectives)


func _on_cutscene_started(_id: String, skippable: bool) -> void:
	_builder.set_cutscene_skippable(skippable)
	show_overlay("UI-WIN-014")


func _on_cutscene_subtitle(speaker: String, text_key: String) -> void:
	_builder.set_cutscene_subtitle(speaker, text_key)
	if not text_key.is_empty():
		_dialogue_history.append("%s: %s" % [tr("speaker_" + speaker) if not speaker.is_empty() else "", tr(text_key)])


func _on_cutscene_skip_progress(ratio: float) -> void:
	_builder.set_skip_progress(ratio)


func _on_cutscene_ended(_id: String, _skipped: bool) -> void:
	hide_window("UI-WIN-014")


func _on_dialogue_requested(speaker: String, text_key: String, options: Array) -> void:
	_builder.show_dialogue(speaker, text_key, options, _dialogue_history)
	if not text_key.is_empty():
		_dialogue_history.append("%s: %s" % [tr("speaker_" + speaker) if not speaker.is_empty() else "", tr(text_key)])
	show_overlay("UI-WIN-013")


func _on_dialogue_closed() -> void:
	hide_window("UI-WIN-013")


func _on_tutorial_triggered(_id: String, text_key: String) -> void:
	if bool(Settings.get_value("show_tutorials", true)):
		_builder.show_tutorial(text_key)
		show_overlay("UI-WIN-021")
		_tut_hide_timer = 10.0
		AudioManager.play_ui("ui_tutorial")


func _on_tutorial_completed(_id: String) -> void:
	hide_window("UI-WIN-021")


func _on_bird_selection_changed(selected_name: String, detail_text: String) -> void:
	_builder.set_bird_selection(selected_name, detail_text)


func _on_bird_command_error(reason_key: String) -> void:
	_builder.show_bird_error(reason_key)


func _on_barricade_changed(bid: String, hp: float, max_hp: float, locked: bool) -> void:
	_builder.set_barricade_status(bid, hp, max_hp, locked)


func _on_error_popup_requested(msg_key: String, detail: String) -> void:
	_builder.set_error_text(msg_key, detail)
	push_window("UI-WIN-022")


func _on_confirm_requested(msg_key: String, ok_cb: Callable, cancel_cb: Callable) -> void:
	request_confirm(msg_key, ok_cb, cancel_cb)


func _on_language_changed(_locale: String) -> void:
	_builder.refresh_all_texts()


func _on_world_action_hint(msg: String) -> void:
	_builder.show_tutorial_raw(msg)
	show_overlay("UI-WIN-021")
	_tut_hide_timer = 4.0


func _process(delta: float) -> void:
	if GameState.current_state == GameState.State.BOOT:
		_boot_timer += delta
	if _vignette_intensity > 0.0:
		_vignette_intensity = maxf(0.0, _vignette_intensity - delta * 0.75)
		if _vignette_rect and _vignette_rect.material is ShaderMaterial:
			(_vignette_rect.material as ShaderMaterial).set_shader_parameter("intensity", _vignette_intensity)
	if _tut_hide_timer > 0.0:
		_tut_hide_timer -= delta
		if _tut_hide_timer <= 0.0:
			hide_window("UI-WIN-021")


func _unhandled_input(event: InputEvent) -> void:
	if GameState.current_state == GameState.State.BOOT:
		if _boot_timer >= 1.0 and (event is InputEventKey or event is InputEventMouseButton or event is InputEventJoypadButton):
			if event.is_pressed():
				AudioManager.play_ui("ui_confirm")
				GameState.change_to(GameState.State.MAIN_MENU, true)
		return

	if event.is_action_pressed("pause"):
		_handle_back_or_pause()
		get_viewport().set_input_as_handled()
		return

	if GameState.is_gameplay_active():
		if event.is_action_pressed("objectives"):
			toggle_overlay("UI-WIN-015")
		elif event.is_action_pressed("map"):
			if is_visible_win("UI-WIN-016"):
				hide_window("UI-WIN-016")
				GameState.change_to(GameState.State.GAMEPLAY_BIRD if GameState.is_bird_eye else GameState.State.GAMEPLAY_EGO)
			else:
				show_overlay("UI-WIN-016")
				GameState.change_to(GameState.State.MAP)
		elif event.is_action_pressed("switch_character_next"):
			toggle_overlay("UI-WIN-011")
		elif event.is_action_pressed("weapon_wheel"):
			toggle_overlay("UI-WIN-012")
	elif GameState.current_state == GameState.State.MAP and event.is_action_pressed("map"):
		hide_window("UI-WIN-016")
		GameState.change_to(GameState.State.GAMEPLAY_BIRD if GameState.is_bird_eye else GameState.State.GAMEPLAY_EGO)


func _handle_back_or_pause() -> void:
	# Always close top-most modal window first
	if _stack.size() > 0:
		var top := _stack[_stack.size() - 1]
		if top == "UI-WIN-008" and _settings_dirty:
			request_confirm("unsaved_settings_confirm", _on_discard_unsaved_settings)
			return
		if top == "UI-WIN-007":
			resume_from_pause()
			return
		pop_window()
		return

	if is_visible_win("UI-WIN-016"):
		hide_window("UI-WIN-016")
		GameState.change_to(GameState.State.GAMEPLAY_BIRD if GameState.is_bird_eye else GameState.State.GAMEPLAY_EGO)
		return
	if is_visible_win("UI-WIN-015"):
		hide_window("UI-WIN-015")
		return
	if is_visible_win("UI-WIN-011"):
		hide_window("UI-WIN-011")
		return
	if is_visible_win("UI-WIN-012"):
		hide_window("UI-WIN-012")
		return

	if GameState.current_state in [GameState.State.GAMEPLAY_EGO, GameState.State.GAMEPLAY_BIRD, GameState.State.CUTSCENE]:
		AudioManager.set_ducking(true)
		_builder.set_pause_cutscene_hint(GameState.current_state == GameState.State.CUTSCENE)
		GameState.change_to(GameState.State.PAUSE)
		push_window("UI-WIN-007")


func _on_discard_unsaved_settings() -> void:
	_settings_dirty = false
	pop_window()


func resume_from_pause() -> void:
	pop_window()
	AudioManager.set_ducking(false)
	var target := GameState.previous_state
	if target in [GameState.State.PAUSE, GameState.State.BOOT, GameState.State.MAIN_MENU]:
		target = GameState.State.GAMEPLAY_EGO
	GameState.change_to(target, true)


func _on_state_changed(_old_s: int, new_s: int) -> void:
	if _menu_backdrop:
		var show_bg: bool = new_s in [GameState.State.BOOT, GameState.State.MAIN_MENU, GameState.State.LOADING]
		_menu_backdrop.visible = show_bg
		if not show_bg:
			var menu_cam: Camera3D = _menu_backdrop.get_node_or_null("MenuCam") as Camera3D
			if menu_cam:
				menu_cam.current = false
	match new_s:
		GameState.State.MAIN_MENU:
			_stack.clear()
			show_only("UI-WIN-002")
			_builder.refresh_menu_buttons()
			AudioManager.play_music("mus_menu", 1.2, true)
			AudioManager.set_ambience("amb_rain_light", true, -5.0)
		GameState.State.LOADING:
			_stack.clear()
			show_only("UI-WIN-006")
		GameState.State.GAMEPLAY_EGO:
			hide_window("UI-WIN-006")
			hide_window("UI-WIN-010")
			show_overlay("UI-WIN-009")
		GameState.State.GAMEPLAY_BIRD:
			hide_window("UI-WIN-006")
			hide_window("UI-WIN-009")
			show_overlay("UI-WIN-010")
		GameState.State.CUTSCENE:
			hide_window("UI-WIN-006")
			hide_window("UI-WIN-009")
			hide_window("UI-WIN-010")


func _on_loading_progress(prog: float, status_key: String) -> void:
	_builder.set_loading_progress(prog, status_key)


func _on_level_loaded(_level_id: String) -> void:
	hide_window("UI-WIN-006")
	_dialogue_history.clear()


func _on_perspective_changed(is_bird: bool) -> void:
	if is_bird:
		hide_window("UI-WIN-009")
		show_overlay("UI-WIN-010")
	else:
		hide_window("UI-WIN-010")
		show_overlay("UI-WIN-009")


func _on_objective_updated(obj_id: String, text_key: String, status: String) -> void:
	if status == "activate_req":
		return
	var found := false
	for o in _active_objectives:
		if o["id"] == obj_id:
			if not text_key.is_empty():
				o["text_key"] = text_key
			o["status"] = status
			found = true
			break
	if not found and not text_key.is_empty():
		_active_objectives.append({"id": obj_id, "text_key": text_key, "status": status})
	_builder.refresh_objectives(_active_objectives)


func _on_game_over(reason_key: String) -> void:
	GameState.change_to(GameState.State.GAME_OVER, true)
	AudioManager.play_music("mus_gameover", 0.4, false)
	_builder.set_gameover_info(reason_key)
	show_only("UI-WIN-017")


func _on_level_complete(summary: Dictionary) -> void:
	GameState.mark_level_complete(GameState.current_level_id)
	SaveSystem.save_game("autosave", {"completed": true})
	GameState.change_to(GameState.State.LEVEL_COMPLETE, true)
	AudioManager.play_music("mus_victory", 0.8, true)
	_builder.set_level_complete_info(summary)
	show_only("UI-WIN-018")


func get_windows_builder() -> UIWindows:
	return _builder


func show_only(win_id: String) -> void:
	for k in windows.keys():
		(windows[k] as Control).visible = (k == win_id)
	_focus_first(windows.get(win_id))


func show_overlay(win_id: String) -> void:
	var w := windows.get(win_id) as Control
	if w:
		w.visible = true


func hide_window(win_id: String) -> void:
	var w := windows.get(win_id) as Control
	if w:
		w.visible = false


func is_visible_win(win_id: String) -> bool:
	var w := windows.get(win_id) as Control
	return w != null and w.visible


func push_window(win_id: String) -> void:
	if not (win_id in _stack):
		_stack.append(win_id)
	show_overlay(win_id)
	_focus_first(windows.get(win_id))


func pop_window() -> void:
	if _stack.is_empty():
		return
	var top: String = _stack.pop_back()
	hide_window(top)
	AudioManager.play_ui("ui_click")


func toggle_overlay(win_id: String) -> void:
	if is_visible_win(win_id):
		hide_window(win_id)
	else:
		show_overlay(win_id)


func request_confirm(message_key: String, on_confirm: Callable, on_cancel: Callable = Callable()) -> void:
	_pending_confirm_ok = on_confirm
	_pending_confirm_cancel = on_cancel
	_builder.set_confirm_text(message_key)
	push_window("UI-WIN-019")


func confirm_accept() -> void:
	pop_window()
	if _pending_confirm_ok.is_valid():
		_pending_confirm_ok.call()


func confirm_cancel() -> void:
	pop_window()
	if _pending_confirm_cancel.is_valid():
		_pending_confirm_cancel.call()


func mark_settings_dirty(dirty: bool) -> void:
	_settings_dirty = dirty


func start_new_game(level_id: String = "level_01") -> void:
	GameState.reset_level_run(level_id)
	SceneLoader.load_level(level_id)


func return_to_main_menu() -> void:
	_stack.clear()
	SceneLoader.unload_current_level()
	AudioManager.set_ducking(false)
	GameState.change_to(GameState.State.MAIN_MENU, true)


func _focus_first(ctrl: Control) -> void:
	if ctrl == null:
		return
	var btn := ctrl.find_child("*", true, false)
	for child in ctrl.find_children("*", "Button", true, false):
		var b := child as Button
		if b.visible and not b.disabled:
			b.grab_focus()
			return
	if btn is Control and (btn as Control).focus_mode != Control.FOCUS_NONE:
		(btn as Control).grab_focus()
