class_name UIWindows
extends Node
## Builds all 22 complete, localized UI windows (UI-WIN-001 through UI-WIN-022).

var _mgr: UIManager
var _nodes: Dictionary = {}
var _btn_continue: Button
var _loading_bar: ProgressBar
var _loading_goal: Label
var _loading_tip: Label
var _hud_hp_bar: ProgressBar
var _hud_bat_bar: ProgressBar
var _hud_bat_box: Control
var _hud_obj_lbl: Label
var _hud_prompt_panel: PanelContainer
var _hud_prompt_lbl: Label
var _hud_prompt_blocked: Label
var _hud_bird_sel: Label
var _hud_bird_err: Label
var _hud_bird_bar: Label
var _hud_bird_obj: Label
var _hud_roster_box: HBoxContainer
var _roster_list_box: VBoxContainer
var _inv_list_box: VBoxContainer
var _cut_speaker: Label
var _cut_text: Label
var _cut_skip_lbl: Label
var _cut_skip_bar: ProgressBar
var _dlg_speaker: Label
var _dlg_text: Label
var _dlg_opts: VBoxContainer
var _dlg_history_panel: PanelContainer
var _dlg_history_text: Label
var _obj_list: VBoxContainer
var _tut_lbl: Label
var _go_reason: Label
var _go_stats: Label
var _lc_info: Label
var _conf_lbl: Label
var _err_lbl: Label
var _pause_cut_lbl: Label
var _pause_skip_cut_btn: Button
var _hud_compass_lbl: Label
var _hud_beacon: ObjectiveBeacon
var _map_canvas: Control
var _map_legend_lbl: Label
var _map_area_lbl: Label
var _settings_tabs: TabContainer
var _save_slots_box: VBoxContainer
var _chapters_box: VBoxContainer
var _save_mode_is_save: bool = false
var _translatable_controls: Array[Dictionary] = []
var _map_player_pos: Vector3 = Vector3(0.0, 0.36, -8.2)
var _map_player_yaw: float = 0.0
var _map_lena_pos: Vector3 = Vector3(-0.35, 0.36, -1.6)
var _map_train_z: float = 0.0
var _map_zombies: Array = []
var _map_goal_pos: Vector3 = Vector3(0.0, 0.36, -39.5)
var _map_has_goal: bool = false
var _map_area_key: String = "area_cab"


func _reg_txt(ctrl: Control, key: String) -> void:
	_translatable_controls.append({"ctrl": ctrl, "key": key})
	if ctrl is Label:
		(ctrl as Label).text = tr(key)
	elif ctrl is Button:
		(ctrl as Button).text = tr(key)
	elif ctrl is CheckButton:
		(ctrl as CheckButton).text = tr(key)


func refresh_all_texts() -> void:
	for entry in _translatable_controls:
		var c: Control = entry["ctrl"]
		var k: String = entry["key"]
		if is_instance_valid(c):
			if c is Label:
				(c as Label).text = tr(k)
			elif c is Button:
				(c as Button).text = tr(k)
			elif c is CheckButton:
				(c as CheckButton).text = tr(k)
	if _settings_tabs:
		var tab_keys: Array[String] = ["tab_graphics", "tab_audio", "tab_controls", "tab_game", "tab_accessibility"]
		for i: int in range(mini(tab_keys.size(), _settings_tabs.get_tab_count())):
			_settings_tabs.set_tab_title(i, tr(tab_keys[i]))
	_refresh_compass_label()
	_refresh_map_texts()
	_rebuild_chapters()
	_rebuild_save_slots()


func _make_root(win_id: String, full_dim: bool = false) -> Control:
	var root := Control.new()
	root.name = win_id
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.visible = false
	root.mouse_filter = Control.MOUSE_FILTER_STOP if full_dim else Control.MOUSE_FILTER_IGNORE
	if full_dim:
		var dim := ColorRect.new()
		dim.set_anchors_preset(Control.PRESET_FULL_RECT)
		dim.color = Color(0.03, 0.04, 0.05, 0.72)
		root.add_child(dim)
	_mgr.add_child(root)
	_nodes[win_id] = root
	return root


func _centered_panel(parent: Control, min_sz: Vector2) -> VBoxContainer:
	var cc := CenterContainer.new()
	cc.set_anchors_preset(Control.PRESET_FULL_RECT)
	parent.add_child(cc)
	var pc := PanelContainer.new()
	pc.custom_minimum_size = min_sz
	cc.add_child(pc)
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 10)
	pc.add_child(vb)
	return vb


func _mk_btn(key: String, cb: Callable) -> Button:
	var b := Button.new()
	_reg_txt(b, key)
	b.pressed.connect(_on_mk_btn_pressed.bind(cb))
	return b


func _on_mk_btn_pressed(cb: Callable) -> void:
	AudioManager.play_ui("ui_click")
	if cb.is_valid():
		cb.call()


func _mk_title(key: String) -> Label:
	var l := Label.new()
	l.add_theme_font_size_override("font_size", 32)
	l.add_theme_color_override("font_color", Color(0.92, 0.90, 0.86))
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_reg_txt(l, key)
	return l


func build_all_windows(mgr: UIManager) -> Dictionary:
	_mgr = mgr
	_build_001_boot()
	_build_002_main_menu()
	_build_003_difficulty()
	_build_004_chapters()
	_build_005_save_load()
	_build_006_loading()
	_build_007_pause()
	_build_008_settings()
	_build_009_hud_ego()
	_build_010_hud_bird()
	_build_011_char_switch()
	_build_012_inventory()
	_build_013_dialogue()
	_build_014_cutscene()
	_build_015_objectives()
	_build_016_map()
	_build_017_gameover()
	_build_018_level_complete()
	_build_019_confirm()
	_build_020_credits()
	_build_021_tutorial()
	_build_022_error()
	return _nodes


func _build_001_boot() -> void:
	var r := _make_root("UI-WIN-001", false)
	var bg := ColorRect.new()
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.color = Color(0.03, 0.035, 0.045, 0.82)
	r.add_child(bg)
	var cc := CenterContainer.new()
	cc.set_anchors_preset(Control.PRESET_FULL_RECT)
	r.add_child(cc)
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 18)
	cc.add_child(vb)
	var studio := Label.new()
	studio.add_theme_font_size_override("font_size", 56)
	studio.add_theme_color_override("font_color", Color(0.92, 0.90, 0.86))
	studio.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_reg_txt(studio, "studio_name")
	vb.add_child(studio)
	var title := Label.new()
	title.add_theme_font_size_override("font_size", 24)
	title.add_theme_color_override("font_color", Color(0.76, 0.36, 0.20))
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_reg_txt(title, "app_title")
	vb.add_child(title)
	var press := Label.new()
	press.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	press.add_theme_color_override("font_color", Color(0.68, 0.72, 0.76))
	_reg_txt(press, "boot_press_any")
	vb.add_child(press)


func _build_002_main_menu() -> void:
	var r := _make_root("UI-WIN-002", false)
	var margin := MarginContainer.new()
	margin.set_anchors_preset(Control.PRESET_LEFT_WIDE)
	margin.offset_left = 72
	margin.offset_top = 110
	margin.offset_right = 440
	margin.offset_bottom = -80
	r.add_child(margin)
	var pc := PanelContainer.new()
	margin.add_child(pc)
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 10)
	pc.add_child(vb)
	var t := Label.new()
	t.add_theme_font_size_override("font_size", 38)
	t.add_theme_color_override("font_color", Color(0.94, 0.92, 0.88))
	_reg_txt(t, "app_title")
	vb.add_child(t)
	var st := Label.new()
	st.add_theme_font_size_override("font_size", 16)
	st.add_theme_color_override("font_color", Color(0.76, 0.36, 0.20))
	_reg_txt(st, "studio_name")
	vb.add_child(st)
	vb.add_child(HSeparator.new())

	_btn_continue = _mk_btn("menu_continue", _on_menu_continue_pressed)
	vb.add_child(_btn_continue)
	vb.add_child(_mk_btn("menu_new_game", _on_push_window.bind("UI-WIN-003")))
	vb.add_child(_mk_btn("menu_chapters", _on_menu_chapters_pressed))
	vb.add_child(_mk_btn("menu_load", _on_menu_load_pressed))
	vb.add_child(_mk_btn("menu_settings", _on_push_window.bind("UI-WIN-008")))
	vb.add_child(_mk_btn("menu_credits", _on_push_window.bind("UI-WIN-020")))
	vb.add_child(_mk_btn("menu_quit", _on_menu_quit_pressed))
	refresh_menu_buttons()


func _on_menu_continue_pressed() -> void:
	var slot: String = SaveSystem.get_latest_slot()
	if not slot.is_empty():
		var d: Dictionary = SaveSystem.load_game(slot)
		if not d.is_empty():
			SceneLoader.load_level(String(d.get("level_id", "level_01")))


func _on_push_window(win_id: String) -> void:
	_mgr.push_window(win_id)


func _on_pop_window() -> void:
	_mgr.pop_window()


func _on_hide_window(win_id: String) -> void:
	_mgr.hide_window(win_id)


func _on_menu_chapters_pressed() -> void:
	_rebuild_chapters()
	_mgr.push_window("UI-WIN-004")


func _on_menu_load_pressed() -> void:
	_save_mode_is_save = false
	_rebuild_save_slots()
	_mgr.push_window("UI-WIN-005")


func _on_menu_quit_pressed() -> void:
	_mgr.request_confirm("quit_confirm", _on_quit_confirmed)


func _on_quit_confirmed() -> void:
	_mgr.get_tree().quit()


func refresh_menu_buttons() -> void:
	if _btn_continue:
		_btn_continue.disabled = not SaveSystem.has_any_save()


func _build_003_difficulty() -> void:
	var r := _make_root("UI-WIN-003", true)
	var vb := _centered_panel(r, Vector2(620, 400))
	vb.add_child(_mk_title("diff_title"))
	for pair in [["easy", "diff_easy", "diff_easy_desc"], ["normal", "diff_normal", "diff_normal_desc"], ["hard", "diff_hard", "diff_hard_desc"]]:
		var diff_id: String = pair[0]
		var box := VBoxContainer.new()
		var b := _mk_btn(pair[1], _on_difficulty_selected.bind(diff_id))
		var desc := Label.new()
		desc.autowrap_mode = TextServer.AUTOWRAP_WORD
		desc.add_theme_font_size_override("font_size", 16)
		desc.add_theme_color_override("font_color", Color(0.70, 0.74, 0.78))
		_reg_txt(desc, pair[2])
		box.add_child(b)
		box.add_child(desc)
		vb.add_child(box)
	var hint := Label.new()
	hint.add_theme_font_size_override("font_size", 15)
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_reg_txt(hint, "diff_change_hint")
	vb.add_child(hint)
	vb.add_child(_mk_btn("btn_back", _on_pop_window))


func _on_difficulty_selected(diff_id: String) -> void:
	Settings.set_value("difficulty", diff_id)
	Settings.save_settings()
	_mgr.pop_window()
	_mgr.start_new_game("level_01")


func _build_004_chapters() -> void:
	var r := _make_root("UI-WIN-004", true)
	var vb := _centered_panel(r, Vector2(760, 580))
	vb.add_child(_mk_title("ch_title"))
	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(720, 440)
	vb.add_child(scroll)
	_chapters_box = VBoxContainer.new()
	_chapters_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_chapters_box.add_theme_constant_override("separation", 8)
	scroll.add_child(_chapters_box)
	_rebuild_chapters()
	vb.add_child(_mk_btn("btn_back", func(): _mgr.pop_window()))


func _rebuild_chapters() -> void:
	if _chapters_box == null:
		return
	for c in _chapters_box.get_children():
		c.queue_free()
	for i in range(1, 13):
		var lid := "level_%02d" % i
		var playable := (i == 1)
		var completed := (lid in GameState.completed_levels)
		var row := PanelContainer.new()
		var hb := HBoxContainer.new()
		hb.add_theme_constant_override("separation", 12)
		if i == 1:
			var key_tex: Texture2D = load("res://assets/textures/ui/ui_keyart_l01.png") as Texture2D
			if key_tex:
				var tr_img := TextureRect.new()
				tr_img.texture = key_tex
				tr_img.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
				tr_img.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
				tr_img.custom_minimum_size = Vector2(148, 84)
				hb.add_child(tr_img)
		var info := VBoxContainer.new()
		info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var nl := Label.new()
		nl.text = tr("ch_l%02d_name" % i)
		var dl := Label.new()
		dl.text = tr("ch_l%02d_desc" % i)
		dl.autowrap_mode = TextServer.AUTOWRAP_WORD
		dl.add_theme_font_size_override("font_size", 15)
		dl.add_theme_color_override("font_color", Color(0.68, 0.72, 0.76))
		info.add_child(nl)
		info.add_child(dl)
		hb.add_child(info)
		var b := Button.new()
		b.text = tr("ch_completed") if completed else (tr("btn_start") if playable else tr("ch_locked"))
		b.disabled = not playable
		if playable:
			b.pressed.connect(_on_chapter_start_pressed.bind(lid))
		hb.add_child(b)
		row.add_child(hb)
		_chapters_box.add_child(row)


func _on_chapter_start_pressed(lid: String) -> void:
	AudioManager.play_ui("ui_confirm")
	_mgr.pop_window()
	_mgr.start_new_game(lid)


func _build_005_save_load() -> void:
	var r := _make_root("UI-WIN-005", true)
	var vb := _centered_panel(r, Vector2(680, 480))
	vb.add_child(_mk_title("save_title"))
	_save_slots_box = VBoxContainer.new()
	_save_slots_box.add_theme_constant_override("separation", 8)
	vb.add_child(_save_slots_box)
	_rebuild_save_slots()
	vb.add_child(_mk_btn("btn_back", func(): _mgr.pop_window()))


func _rebuild_save_slots() -> void:
	if _save_slots_box == null:
		return
	for c in _save_slots_box.get_children():
		c.queue_free()
	var idx := 0
	for slot_id in SaveSystem.SLOTS:
		var meta := SaveSystem.get_slot_meta(slot_id)
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 8)
		var lbl := Label.new()
		lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var title := tr("save_autosave") if slot_id == "autosave" else (tr("save_slot") % idx)
		if meta.is_empty():
			lbl.text = "%s — %s" % [title, tr("save_empty")]
		elif bool(meta.get("corrupt", false)):
			lbl.text = "%s — %s" % [title, tr("err_save_corrupt")]
		else:
			lbl.text = "%s | %s | %s | %ds" % [title, String(meta.get("level_id", "")), String(meta.get("date", "")), int(meta.get("play_time_sec", 0))]
		row.add_child(lbl)
		if _save_mode_is_save and slot_id != "autosave":
			var sb := Button.new()
			sb.text = tr("btn_save")
			sb.pressed.connect(_on_save_slot_pressed.bind(slot_id, not meta.is_empty()))
			row.add_child(sb)
		elif not meta.is_empty() and not bool(meta.get("corrupt", false)):
			var lb := Button.new()
			lb.text = tr("btn_load")
			lb.pressed.connect(_on_load_slot_pressed.bind(slot_id))
			row.add_child(lb)
		if not meta.is_empty():
			var db := Button.new()
			db.text = tr("btn_delete")
			db.pressed.connect(_on_delete_slot_pressed.bind(slot_id))
			row.add_child(db)
		_save_slots_box.add_child(row)
		idx += 1


func _infer_stage_from_checkpoint() -> int:
	var cp: String = GameState.current_checkpoint
	if cp.begins_with("SCN-L01-"):
		var s: String = cp.substr(8)
		if s.is_valid_int():
			return int(s)
	return 1


func _on_save_slot_pressed(slot_id: String, has_existing: bool) -> void:
	if has_existing:
		_mgr.request_confirm("save_overwrite_confirm", _on_save_slot_confirmed.bind(slot_id))
	else:
		_on_save_slot_confirmed(slot_id)


func _on_save_slot_confirmed(slot_id: String) -> void:
	SaveSystem.save_game(slot_id, {"stage": _infer_stage_from_checkpoint()})
	_rebuild_save_slots()


func _on_load_slot_pressed(slot_id: String) -> void:
	var d: Dictionary = SaveSystem.load_game(slot_id)
	if not d.is_empty():
		_mgr.pop_window()
		SceneLoader.load_level(String(d.get("level_id", "level_01")))


func _on_delete_slot_pressed(slot_id: String) -> void:
	_mgr.request_confirm("save_delete_confirm", _on_delete_slot_confirmed.bind(slot_id))


func _on_delete_slot_confirmed(slot_id: String) -> void:
	SaveSystem.delete_slot(slot_id)
	_rebuild_save_slots()


func _build_006_loading() -> void:
	var r := _make_root("UI-WIN-006", true)
	var bg_tex: Texture2D = load("res://assets/textures/ui/ui_keyart_l01.png") as Texture2D
	if bg_tex:
		var bg_img := TextureRect.new()
		bg_img.set_anchors_preset(Control.PRESET_FULL_RECT)
		bg_img.texture = bg_tex
		bg_img.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		bg_img.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		bg_img.modulate = Color(0.55, 0.58, 0.62, 0.85)
		r.add_child(bg_img)
	var vb := _centered_panel(r, Vector2(680, 260))
	vb.add_child(_mk_title("ch_l01_name"))
	_loading_goal = Label.new()
	_loading_goal.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_reg_txt(_loading_goal, "loading_default_goal")
	vb.add_child(_loading_goal)
	_loading_bar = ProgressBar.new()
	_loading_bar.max_value = 100.0
	_loading_bar.custom_minimum_size = Vector2(560, 26)
	vb.add_child(_loading_bar)
	_loading_tip = Label.new()
	_loading_tip.autowrap_mode = TextServer.AUTOWRAP_WORD
	_loading_tip.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_loading_tip.add_theme_font_size_override("font_size", 16)
	_loading_tip.add_theme_color_override("font_color", Color(0.68, 0.72, 0.76))
	_reg_txt(_loading_tip, "loading_tip_1")
	vb.add_child(_loading_tip)


func set_loading_progress(prog: float, status_key: String) -> void:
	if _loading_bar:
		_loading_bar.value = prog * 100.0
	if _loading_goal and not status_key.is_empty():
		_loading_goal.text = tr(status_key)


func _build_007_pause() -> void:
	var r := _make_root("UI-WIN-007", true)
	var vb := _centered_panel(r, Vector2(460, 420))
	vb.add_child(_mk_title("pause_title"))
	_pause_cut_lbl = Label.new()
	_pause_cut_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_pause_cut_lbl.add_theme_color_override("font_color", Color(0.84, 0.45, 0.24))
	_reg_txt(_pause_cut_lbl, "pause_cutscene_hint")
	_pause_cut_lbl.visible = false
	vb.add_child(_pause_cut_lbl)
	_pause_skip_cut_btn = _mk_btn("btn_skip_cutscene", _on_pause_skip_cutscene_pressed)
	_pause_skip_cut_btn.visible = false
	vb.add_child(_pause_skip_cut_btn)
	vb.add_child(_mk_btn("btn_resume", _on_pause_resume_pressed))
	vb.add_child(_mk_btn("pause_objectives", _on_pause_objectives_pressed))
	vb.add_child(_mk_btn("menu_settings", _on_pause_settings_pressed))
	vb.add_child(_mk_btn("btn_save", _on_pause_save_pressed))
	vb.add_child(_mk_btn("btn_restart_chapter", _on_pause_restart_pressed))
	vb.add_child(_mk_btn("btn_main_menu", _on_pause_main_menu_pressed))


func _on_pause_resume_pressed() -> void:
	_mgr.resume_from_pause()


func _on_pause_skip_cutscene_pressed() -> void:
	set_pause_cutscene_hint(false)
	if _mgr == null:
		return
	_mgr.pop_window()
	AudioManager.set_ducking(false)
	var cp: CutscenePlayer = _find_cutscene_player(_mgr.get_tree().root)
	if cp != null:
		cp.stop_and_skip()
	if GameState.current_state == GameState.State.PAUSE:
		var target: int = GameState.previous_state
		if target in [GameState.State.PAUSE, GameState.State.BOOT, GameState.State.MAIN_MENU, GameState.State.CUTSCENE]:
			target = GameState.State.GAMEPLAY_EGO
		GameState.change_to(target, true)


func _find_cutscene_player(node: Node) -> CutscenePlayer:
	if node == null:
		return null
	if node is CutscenePlayer:
		return node as CutscenePlayer
	for child: Node in node.get_children():
		var found: CutscenePlayer = _find_cutscene_player(child)
		if found != null:
			return found
	return null


func _on_pause_objectives_pressed() -> void:
	_mgr.toggle_overlay("UI-WIN-015")


func _on_pause_settings_pressed() -> void:
	_mgr.push_window("UI-WIN-008")


func _on_pause_save_pressed() -> void:
	_save_mode_is_save = true
	_rebuild_save_slots()
	_mgr.push_window("UI-WIN-005")


func _on_pause_restart_pressed() -> void:
	_mgr.request_confirm("restart_confirm", _on_pause_restart_confirmed)


func _on_pause_restart_confirmed() -> void:
	_mgr.pop_window()
	var lvl: String = GameState.current_level_id if not GameState.current_level_id.is_empty() else "level_01"
	_mgr.start_new_game(lvl)


func _on_pause_main_menu_pressed() -> void:
	_mgr.return_to_main_menu()


func set_pause_cutscene_hint(show_hint: bool) -> void:
	if _pause_cut_lbl:
		_pause_cut_lbl.visible = show_hint
	if _pause_skip_cut_btn:
		_pause_skip_cut_btn.visible = show_hint


func _build_008_settings() -> void:
	var r := _make_root("UI-WIN-008", true)
	var vb := _centered_panel(r, Vector2(760, 560))
	vb.add_child(_mk_title("settings_title"))
	var tabs := TabContainer.new()
	tabs.custom_minimum_size = Vector2(720, 410)
	_settings_tabs = tabs
	vb.add_child(tabs)

	# Graphics tab
	var g := VBoxContainer.new()
	g.name = tr("tab_graphics")
	g.add_theme_constant_override("separation", 8)
	var q_row := HBoxContainer.new()
	var ql := Label.new()
	_reg_txt(ql, "set_quality")
	ql.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	q_row.add_child(ql)
	for qpair in [["high", "set_q_high"], ["medium", "set_q_medium"], ["low", "set_q_low"]]:
		var qk: String = qpair[0]
		var qb := _mk_btn(qpair[1], _on_settings_quality_pressed.bind(qk))
		q_row.add_child(qb)
	g.add_child(q_row)
	for chk in [["fullscreen", "set_fullscreen"], ["vsync", "set_vsync"], ["ssao", "set_ssao"], ["ssil", "set_ssil"], ["glow", "set_glow"], ["fog", "set_fog"], ["cam_shake", "set_cam_shake"]]:
		g.add_child(_mk_toggle(chk[0], chk[1]))
	g.add_child(_mk_slider("fov", "set_fov", 70.0, 100.0, 1.0))
	g.add_child(_mk_slider("render_scale", "set_render_scale", 0.65, 1.0, 0.05))
	tabs.add_child(g)

	# Audio tab
	var a := VBoxContainer.new()
	a.name = tr("tab_audio")
	a.add_theme_constant_override("separation", 8)
	for bkey in [["bus_master", "set_bus_master"], ["bus_music", "set_bus_music"], ["bus_ambience", "set_bus_ambience"], ["bus_sfx", "set_bus_sfx"], ["bus_voice", "set_bus_voice"], ["bus_ui", "set_bus_ui"]]:
		a.add_child(_mk_slider(bkey[0], bkey[1], 0.0, 1.0, 0.05))
	a.add_child(_mk_toggle("subtitles", "set_subtitles"))
	a.add_child(_mk_toggle("mono_audio", "set_mono_audio"))
	a.add_child(_mk_toggle("night_mode", "set_night_mode"))
	tabs.add_child(a)

	# Controls tab
	var c := VBoxContainer.new()
	c.name = tr("tab_controls")
	c.add_theme_constant_override("separation", 8)
	c.add_child(_mk_slider("sens_ego", "set_sens_ego", 0.001, 0.008, 0.0002))
	c.add_child(_mk_slider("sens_bird", "set_sens_bird", 0.4, 2.2, 0.1))
	c.add_child(_mk_toggle("invert_y", "set_invert_y"))
	c.add_child(_mk_toggle("vibration", "set_vibration"))
	var bind_lbl := Label.new()
	bind_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD
	_reg_txt(bind_lbl, "controls_summary")
	c.add_child(bind_lbl)
	tabs.add_child(c)

	# Game tab
	var gm := VBoxContainer.new()
	gm.name = tr("tab_game")
	gm.add_theme_constant_override("separation", 8)
	var lang_row := HBoxContainer.new()
	var ll := Label.new()
	_reg_txt(ll, "set_language")
	ll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lang_row.add_child(ll)
	for loc in ["de", "en"]:
		var loc_id: String = loc
		var lb := Button.new()
		lb.text = loc.to_upper()
		lb.pressed.connect(_on_settings_language_pressed.bind(loc_id))
		lang_row.add_child(lb)
	gm.add_child(lang_row)
	gm.add_child(_mk_slider("subtitle_size", "set_subtitle_size", 18.0, 32.0, 1.0))
	gm.add_child(_mk_toggle("subtitle_bg", "set_subtitle_bg"))
	gm.add_child(_mk_slider("hud_scale", "set_hud_scale", 0.8, 1.25, 0.05))
	gm.add_child(_mk_toggle("show_markers", "set_markers"))
	gm.add_child(_mk_toggle("show_tutorials", "set_tutorials"))
	tabs.add_child(gm)

	# Accessibility tab
	var acc := VBoxContainer.new()
	acc.name = tr("tab_accessibility")
	acc.add_theme_constant_override("separation", 8)
	acc.add_child(_mk_toggle("hold_interact", "set_hold_interact"))
	acc.add_child(_mk_toggle("aim_assist", "set_aim_assist"))
	acc.add_child(_mk_toggle("flicker_reduce", "set_flicker_reduce"))
	acc.add_child(_mk_toggle("colorblind_markers", "set_colorblind"))
	tabs.add_child(acc)

	var btns := HBoxContainer.new()
	btns.alignment = BoxContainer.ALIGNMENT_END
	btns.add_theme_constant_override("separation", 10)
	btns.add_child(_mk_btn("btn_reset", _on_settings_reset_pressed))
	btns.add_child(_mk_btn("btn_apply", _on_settings_apply_pressed))
	btns.add_child(_mk_btn("btn_back", _on_settings_back_pressed))
	vb.add_child(btns)


func _on_settings_quality_pressed(qk: String) -> void:
	Settings.apply_quality_preset(qk)
	_mgr.mark_settings_dirty(true)


func _on_settings_language_pressed(loc_id: String) -> void:
	Settings.set_value("language", loc_id)
	_mgr.mark_settings_dirty(true)


func _on_settings_reset_pressed() -> void:
	Settings.reset_defaults()
	_mgr.mark_settings_dirty(false)


func _on_settings_apply_pressed() -> void:
	Settings.save_settings()
	_mgr.mark_settings_dirty(false)
	_mgr.pop_window()


func _on_settings_back_pressed() -> void:
	if _mgr._settings_dirty:
		_mgr.request_confirm("unsaved_settings_confirm", _on_settings_discard_confirmed)
	else:
		_mgr.pop_window()


func _on_settings_discard_confirmed() -> void:
	_mgr.mark_settings_dirty(false)
	_mgr.pop_window()


func _mk_toggle(key: String, label_key: String) -> CheckButton:
	var cb := CheckButton.new()
	_reg_txt(cb, label_key)
	cb.button_pressed = bool(Settings.get_value(key, false))
	cb.toggled.connect(_on_setting_toggled.bind(key))
	return cb


func _on_setting_toggled(v: bool, key: String) -> void:
	Settings.set_value(key, v)
	_mgr.mark_settings_dirty(true)


func _mk_slider(key: String, label_key: String, mn: float, mx: float, st: float) -> HBoxContainer:
	var row := HBoxContainer.new()
	var l := Label.new()
	_reg_txt(l, label_key)
	l.custom_minimum_size = Vector2(260, 0)
	var s := HSlider.new()
	s.min_value = mn
	s.max_value = mx
	s.step = st
	s.value = float(Settings.get_value(key, mn))
	s.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	s.value_changed.connect(_on_setting_slider_changed.bind(key))
	row.add_child(l)
	row.add_child(s)
	return row


func _on_setting_slider_changed(v: float, key: String) -> void:
	Settings.set_value(key, v)
	_mgr.mark_settings_dirty(true)


func _build_009_hud_ego() -> void:
	var r := _make_root("UI-WIN-009", false)
	_hud_beacon = ObjectiveBeacon.new()
	_hud_beacon.name = "ObjectiveBeacon"
	r.add_child(_hud_beacon)

	# Top-center heading compass
	var compass_panel := PanelContainer.new()
	compass_panel.set_anchors_preset(Control.PRESET_CENTER_TOP)
	compass_panel.offset_left = -220
	compass_panel.offset_top = 18
	compass_panel.offset_right = 220
	compass_panel.offset_bottom = 58
	compass_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hud_compass_lbl = Label.new()
	_hud_compass_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_hud_compass_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_hud_compass_lbl.add_theme_font_size_override("font_size", 16)
	_hud_compass_lbl.add_theme_color_override("font_color", Color(0.95, 0.90, 0.80))
	_hud_compass_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	compass_panel.add_child(_hud_compass_lbl)
	r.add_child(compass_panel)
	_refresh_compass_label()

	# Crosshair
	var ch := ColorRect.new()
	ch.size = Vector2(6, 6)
	ch.set_anchors_preset(Control.PRESET_CENTER)
	ch.offset_left = -3
	ch.offset_top = -3
	ch.offset_right = 3
	ch.offset_bottom = 3
	ch.color = Color(0.92, 0.92, 0.90, 0.72)
	ch.mouse_filter = Control.MOUSE_FILTER_IGNORE
	r.add_child(ch)

	# Top-left health + battery
	var tl := PanelContainer.new()
	tl.position = Vector2(24, 24)
	var tlv := VBoxContainer.new()
	var hp_lbl := Label.new()
	hp_lbl.add_theme_font_size_override("font_size", 16)
	_reg_txt(hp_lbl, "hud_health")
	_hud_hp_bar = ProgressBar.new()
	_hud_hp_bar.custom_minimum_size = Vector2(210, 16)
	_hud_hp_bar.value = 100
	tlv.add_child(hp_lbl)
	tlv.add_child(_hud_hp_bar)
	_hud_bat_box = VBoxContainer.new()
	var bl := Label.new()
	bl.add_theme_font_size_override("font_size", 16)
	_reg_txt(bl, "hud_battery")
	_hud_bat_bar = ProgressBar.new()
	_hud_bat_bar.custom_minimum_size = Vector2(210, 14)
	_hud_bat_bar.value = 100
	_hud_bat_box.add_child(bl)
	_hud_bat_box.add_child(_hud_bat_bar)
	_hud_bat_box.visible = false
	tlv.add_child(_hud_bat_box)
	tl.add_child(tlv)
	r.add_child(tl)

	# Top-right objective + mode badge
	var trp := PanelContainer.new()
	trp.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	trp.offset_left = -460
	trp.offset_top = 24
	trp.offset_right = -24
	var trv := VBoxContainer.new()
	var mode_lbl := Label.new()
	mode_lbl.add_theme_font_size_override("font_size", 14)
	mode_lbl.add_theme_color_override("font_color", Color(0.76, 0.36, 0.20))
	_reg_txt(mode_lbl, "hud_ego_mode")
	_hud_obj_lbl = Label.new()
	_hud_obj_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD
	_hud_obj_lbl.add_theme_font_size_override("font_size", 17)
	trv.add_child(mode_lbl)
	trv.add_child(_hud_obj_lbl)
	trp.add_child(trv)
	r.add_child(trp)

	# Bottom-left roster strip
	_hud_roster_box = HBoxContainer.new()
	_hud_roster_box.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	_hud_roster_box.offset_left = 24
	_hud_roster_box.offset_top = -86
	_hud_roster_box.offset_right = 520
	_hud_roster_box.offset_bottom = -24
	r.add_child(_hud_roster_box)

	# Bottom-center interaction prompt
	_hud_prompt_panel = PanelContainer.new()
	_hud_prompt_panel.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	_hud_prompt_panel.offset_left = -240
	_hud_prompt_panel.offset_top = -128
	_hud_prompt_panel.offset_right = 240
	_hud_prompt_panel.offset_bottom = -64
	_hud_prompt_panel.visible = false
	var pv := VBoxContainer.new()
	_hud_prompt_lbl = Label.new()
	_hud_prompt_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_hud_prompt_blocked = Label.new()
	_hud_prompt_blocked.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_hud_prompt_blocked.add_theme_color_override("font_color", Color(0.90, 0.32, 0.22))
	_hud_prompt_blocked.add_theme_font_size_override("font_size", 15)
	pv.add_child(_hud_prompt_lbl)
	pv.add_child(_hud_prompt_blocked)
	_hud_prompt_panel.add_child(pv)
	r.add_child(_hud_prompt_panel)


func _build_010_hud_bird() -> void:
	var r := _make_root("UI-WIN-010", false)
	var top := PanelContainer.new()
	top.set_anchors_preset(Control.PRESET_TOP_WIDE)
	top.offset_left = 24
	top.offset_top = 18
	top.offset_right = -24
	top.offset_bottom = 82
	var hb := HBoxContainer.new()
	var mode_l := Label.new()
	mode_l.add_theme_color_override("font_color", Color(0.84, 0.44, 0.22))
	_reg_txt(mode_l, "hud_bird_mode")
	hb.add_child(mode_l)
	_hud_bird_obj = Label.new()
	_hud_bird_obj.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_hud_bird_obj.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hb.add_child(_hud_bird_obj)
	_hud_bird_bar = Label.new()
	_hud_bird_bar.add_theme_font_size_override("font_size", 16)
	hb.add_child(_hud_bird_bar)
	top.add_child(hb)
	r.add_child(top)

	var bot := PanelContainer.new()
	bot.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	bot.offset_left = 24
	bot.offset_top = -92
	bot.offset_right = -24
	bot.offset_bottom = -20
	var bvb := VBoxContainer.new()
	var bhb := HBoxContainer.new()
	bhb.add_theme_constant_override("separation", 10)
	_hud_bird_sel = Label.new()
	_hud_bird_sel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_hud_bird_sel.text = tr("hud_no_selection")
	bhb.add_child(_hud_bird_sel)
	for cmd_pair in [["move", "hud_cmd_move"], ["push", "hud_cmd_push"], ["hold", "hud_cmd_hold"], ["interact", "hud_cmd_interact"], ["drive", "hud_cmd_drive"]]:
		var cmd_id: String = cmd_pair[0]
		bhb.add_child(_mk_btn(cmd_pair[1], _on_bird_cmd_pressed.bind(cmd_id)))
	bhb.add_child(_mk_btn("hud_ego_mode", _on_bird_toggle_ego_pressed))
	_hud_bird_err = Label.new()
	_hud_bird_err.add_theme_color_override("font_color", Color(0.92, 0.30, 0.22))
	_hud_bird_err.add_theme_font_size_override("font_size", 15)
	bvb.add_child(bhb)
	bvb.add_child(_hud_bird_err)
	bot.add_child(bvb)
	r.add_child(bot)


func _on_bird_cmd_pressed(cmd_id: String) -> void:
	var rig: PerspectiveRig = _mgr.get_tree().get_first_node_in_group("perspective_rig") as PerspectiveRig
	if rig != null:
		rig.set_command_mode(cmd_id)


func _on_bird_toggle_ego_pressed() -> void:
	var rig: PerspectiveRig = _mgr.get_tree().get_first_node_in_group("perspective_rig") as PerspectiveRig
	if rig != null:
		rig.toggle_perspective()


func _build_011_char_switch() -> void:
	var r := _make_root("UI-WIN-011", true)
	var vb := _centered_panel(r, Vector2(560, 380))
	vb.add_child(_mk_title("char_switch_title"))
	_roster_list_box = VBoxContainer.new()
	_roster_list_box.add_theme_constant_override("separation", 8)
	vb.add_child(_roster_list_box)
	vb.add_child(_mk_btn("btn_close", func(): _mgr.hide_window("UI-WIN-011")))


func _build_012_inventory() -> void:
	var r := _make_root("UI-WIN-012", true)
	var vb := _centered_panel(r, Vector2(520, 380))
	vb.add_child(_mk_title("inv_title"))
	_inv_list_box = VBoxContainer.new()
	_inv_list_box.add_theme_constant_override("separation", 6)
	vb.add_child(_inv_list_box)
	vb.add_child(_mk_btn("btn_close", func(): _mgr.hide_window("UI-WIN-012")))


func _build_013_dialogue() -> void:
	var r := _make_root("UI-WIN-013", false)
	var bot := PanelContainer.new()
	bot.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	bot.offset_left = 140
	bot.offset_top = -230
	bot.offset_right = -140
	bot.offset_bottom = -32
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 8)
	var top_r := HBoxContainer.new()
	_dlg_speaker = Label.new()
	_dlg_speaker.add_theme_color_override("font_color", Color(0.84, 0.44, 0.22))
	_dlg_speaker.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top_r.add_child(_dlg_speaker)
	top_r.add_child(_mk_btn("btn_history", _on_dlg_history_toggled))
	vb.add_child(top_r)
	_dlg_text = Label.new()
	_dlg_text.autowrap_mode = TextServer.AUTOWRAP_WORD
	vb.add_child(_dlg_text)
	_dlg_opts = VBoxContainer.new()
	vb.add_child(_dlg_opts)
	bot.add_child(vb)
	r.add_child(bot)

	_dlg_history_panel = PanelContainer.new()
	_dlg_history_panel.position = Vector2(140, 120)
	_dlg_history_panel.custom_minimum_size = Vector2(640, 260)
	_dlg_history_panel.visible = false
	_dlg_history_text = Label.new()
	_dlg_history_text.autowrap_mode = TextServer.AUTOWRAP_WORD
	_dlg_history_panel.add_child(_dlg_history_text)
	r.add_child(_dlg_history_panel)


func _build_014_cutscene() -> void:
	var r := _make_root("UI-WIN-014", false)
	var sub_p := PanelContainer.new()
	sub_p.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	sub_p.offset_left = 180
	sub_p.offset_top = -170
	sub_p.offset_right = -180
	sub_p.offset_bottom = -62
	var vb := VBoxContainer.new()
	_cut_speaker = Label.new()
	_cut_speaker.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_cut_speaker.add_theme_color_override("font_color", Color(0.84, 0.44, 0.22))
	_cut_text = Label.new()
	_cut_text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_cut_text.autowrap_mode = TextServer.AUTOWRAP_WORD
	vb.add_child(_cut_speaker)
	vb.add_child(_cut_text)
	sub_p.add_child(vb)
	r.add_child(sub_p)

	var skip_box := PanelContainer.new()
	skip_box.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	skip_box.offset_left = -360
	skip_box.offset_top = 24
	skip_box.offset_right = -24
	var sv := VBoxContainer.new()
	_cut_skip_lbl = Label.new()
	_cut_skip_lbl.add_theme_font_size_override("font_size", 15)
	_reg_txt(_cut_skip_lbl, "cutscene_skip_hold")
	_cut_skip_bar = ProgressBar.new()
	_cut_skip_bar.max_value = 100.0
	_cut_skip_bar.custom_minimum_size = Vector2(280, 10)
	var ph := Label.new()
	ph.add_theme_font_size_override("font_size", 14)
	_reg_txt(ph, "cutscene_pause_hint")
	sv.add_child(_cut_skip_lbl)
	sv.add_child(_cut_skip_bar)
	sv.add_child(ph)
	skip_box.add_child(sv)
	r.add_child(skip_box)


func _build_015_objectives() -> void:
	var r := _make_root("UI-WIN-015", false)
	var p := PanelContainer.new()
	p.position = Vector2(36, 130)
	p.custom_minimum_size = Vector2(460, 420)
	var vb := VBoxContainer.new()
	vb.add_child(_mk_title("obj_title"))
	_obj_list = VBoxContainer.new()
	_obj_list.add_theme_constant_override("separation", 6)
	vb.add_child(_obj_list)
	vb.add_child(_mk_toggle("show_markers", "obj_markers_toggle"))
	vb.add_child(_mk_btn("btn_close", func(): _mgr.hide_window("UI-WIN-015")))
	p.add_child(vb)
	r.add_child(p)


func _build_016_map() -> void:
	var r := _make_root("UI-WIN-016", true)
	var vb := _centered_panel(r, Vector2(820, 440))
	vb.add_child(_mk_title("map_title"))
	_map_area_lbl = Label.new()
	_map_area_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_map_area_lbl.add_theme_font_size_override("font_size", 16)
	_map_area_lbl.add_theme_color_override("font_color", Color(0.95, 0.56, 0.18))
	vb.add_child(_map_area_lbl)
	_map_canvas = Control.new()
	_map_canvas.custom_minimum_size = Vector2(760, 240)
	_map_canvas.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_map_canvas.draw.connect(_on_map_canvas_draw)
	vb.add_child(_map_canvas)
	_map_legend_lbl = Label.new()
	_map_legend_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_map_legend_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD
	_map_legend_lbl.add_theme_font_size_override("font_size", 15)
	vb.add_child(_map_legend_lbl)
	_refresh_map_texts()
	vb.add_child(_mk_btn("btn_close", _on_map_close_pressed))


func _on_map_close_pressed() -> void:
	_mgr.hide_window("UI-WIN-016")
	GameState.change_to(GameState.State.GAMEPLAY_BIRD if GameState.is_bird_eye else GameState.State.GAMEPLAY_EGO)


func update_live_map(player_pos: Vector3, player_yaw: float, lena_pos: Vector3, train_z: float, zombies: Array, goal_pos: Vector3, area_key: String = "") -> void:
	_map_player_pos = player_pos
	_map_player_yaw = player_yaw
	_map_lena_pos = lena_pos
	_map_train_z = train_z
	_map_zombies = zombies.duplicate()
	_map_goal_pos = goal_pos
	_map_has_goal = is_finite(goal_pos.x) and is_finite(goal_pos.y) and is_finite(goal_pos.z) and goal_pos.length_squared() < 1e8
	_map_area_key = area_key if not area_key.is_empty() else _infer_area_key(player_pos, train_z)
	_refresh_compass_label()
	_refresh_map_texts()


func set_objective_beacon(pos: Vector3, label_text: String = "") -> void:
	if _hud_beacon:
		_hud_beacon.set_target(pos, label_text)


func clear_objective_beacon() -> void:
	if _hud_beacon:
		_hud_beacon.clear_target()


func get_objective_beacon() -> ObjectiveBeacon:
	return _hud_beacon


func _heading_from_yaw(yaw: float) -> String:
	var keys: Array[String] = [
		"hud_compass_n",
		"hud_compass_ne",
		"hud_compass_e",
		"hud_compass_se",
		"hud_compass_s",
		"hud_compass_sw",
		"hud_compass_w",
		"hud_compass_nw",
	]
	var fallbacks: Array[String] = ["N", "NO", "O", "SO", "S", "SW", "W", "NW"]
	var fwd_x: float = -sin(yaw)
	var fwd_z: float = -cos(yaw)
	var deg: float = rad_to_deg(atan2(fwd_x, -fwd_z))
	var idx: int = int(floor(fposmod(deg + 22.5, 360.0) / 45.0)) % 8
	var k: String = keys[idx]
	var translated: String = tr(k)
	return translated if translated != k else fallbacks[idx]


func _infer_area_key(pos: Vector3, train_z: float) -> String:
	if pos.z > 165.0:
		return "area_viaduct"
	if pos.z > 65.0:
		return "area_valley_town"
	if pos.z > 18.0:
		return "area_forest_approach"
	if pos.z <= -39.5:
		return "area_shaft"
	if pos.z >= -1.5 and pos.z <= 7.0 and pos.x >= 1.9:
		return "area_siding"
	if absf(pos.x) < 1.85:
		if pos.z >= train_z - 8.3 and pos.z < train_z - 3.8:
			return "area_cab"
		if pos.z >= train_z - 3.8 and pos.z <= train_z + 4.6:
			return "area_wagon1"
		if pos.z > train_z + 4.6 and pos.z <= train_z + 13.2:
			return "area_wagon2"
	return "area_tunnel"


func _refresh_compass_label() -> void:
	if _hud_compass_lbl == null:
		return
	var area_k: String = _map_area_key if not _map_area_key.is_empty() else _infer_area_key(_map_player_pos, _map_train_z)
	_hud_compass_lbl.text = "%s  ·  %s" % [_heading_from_yaw(_map_player_yaw), tr(area_k)]


func _refresh_map_texts() -> void:
	if _map_area_lbl:
		var area_k: String = _map_area_key if not _map_area_key.is_empty() else _infer_area_key(_map_player_pos, _map_train_z)
		_map_area_lbl.text = "%s  ·  %s" % [_heading_from_yaw(_map_player_yaw), tr(area_k)]
	if _map_legend_lbl:
		_map_legend_lbl.text = "%s  ·  %s  ·  %s  ·  %s  ·  %s" % [
			tr("map_legend_train"),
			tr("map_legend_player"),
			tr("map_legend_lena"),
			tr("map_legend_zombie"),
			tr("map_legend_goal"),
		]
	if _map_canvas:
		_map_canvas.queue_redraw()


func _world_to_map(world_pos: Vector3, canvas_size: Vector2) -> Vector2:
	var z_left: float = 24.0
	var z_right: float = -48.0
	var x_top: float = -6.0
	var x_bot: float = 7.0
	var nx: float = clampf((z_left - world_pos.z) / (z_left - z_right), 0.02, 0.98)
	var ny: float = clampf((world_pos.x - x_top) / (x_bot - x_top), 0.06, 0.94)
	return Vector2(nx * canvas_size.x, ny * canvas_size.y)


func _on_map_canvas_draw() -> void:
	if _map_canvas == null:
		return
	var csize: Vector2 = _map_canvas.size
	if csize.x <= 1.0 or csize.y <= 1.0:
		csize = Vector2(760.0, 240.0)

	# Tactical backdrop + border
	_map_canvas.draw_rect(Rect2(Vector2.ZERO, csize), Color(0.05, 0.065, 0.085, 0.96), true)
	_map_canvas.draw_rect(Rect2(Vector2.ZERO, csize), Color(0.26, 0.32, 0.40, 0.92), false, 1.5)

	# Subtle 10m grid lines
	for gz in [20.0, 10.0, 0.0, -10.0, -20.0, -30.0, -40.0]:
		var gx: float = _world_to_map(Vector3(0.0, 0.0, gz), csize).x
		_map_canvas.draw_line(Vector2(gx, 8.0), Vector2(gx, csize.y - 8.0), Color(0.14, 0.17, 0.22, 0.55), 1.0)

	# Tunnel corridor + rear-right side passage (Z=+1.8..+6.6) + maintenance shaft geometry
	var wall_top_l: Vector2 = _world_to_map(Vector3(-4.05, 0.0, 18.0), csize)
	var wall_top_r: Vector2 = _world_to_map(Vector3(-4.05, 0.0, -39.5), csize)
	var wall_bot_l: Vector2 = _world_to_map(Vector3(4.05, 0.0, 18.0), csize)
	var wall_bot_s1: Vector2 = _world_to_map(Vector3(4.05, 0.0, 6.6), csize)
	var wall_bot_s2: Vector2 = _world_to_map(Vector3(4.05, 0.0, 1.8), csize)
	var wall_bot_r: Vector2 = _world_to_map(Vector3(4.05, 0.0, -39.5), csize)
	var wall_col := Color(0.36, 0.42, 0.48, 0.85)
	_map_canvas.draw_line(wall_top_l, wall_top_r, wall_col, 2.0)
	_map_canvas.draw_line(wall_bot_l, wall_bot_s1, wall_col, 2.0)
	_map_canvas.draw_line(wall_bot_s2, wall_bot_r, wall_col, 2.0)

	# Side passage alcove (physically behind RearWagon after drive: Z=+1.8..+6.6)
	var sp_tl: Vector2 = _world_to_map(Vector3(4.05, 0.0, 6.6), csize)
	var sp_br: Vector2 = _world_to_map(Vector3(6.4, 0.0, 1.8), csize)
	_map_canvas.draw_rect(Rect2(sp_tl, sp_br - sp_tl), Color(0.11, 0.14, 0.18, 0.85), true)
	_map_canvas.draw_rect(Rect2(sp_tl, sp_br - sp_tl), wall_col, false, 1.5)

	# Maintenance shaft chamber
	var sh_tl: Vector2 = _world_to_map(Vector3(-2.0, 0.0, -39.5), csize)
	var sh_br: Vector2 = _world_to_map(Vector3(2.0, 0.0, -47.0), csize)
	_map_canvas.draw_rect(Rect2(sh_tl, sh_br - sh_tl), Color(0.10, 0.16, 0.22, 0.90), true)
	_map_canvas.draw_rect(Rect2(sh_tl, sh_br - sh_tl), Color(0.45, 0.65, 0.82, 0.85), false, 1.5)

	# Main track + rear-right siding track ((0, -0.5) -> (3.4, +3.8))
	var tr_start: Vector2 = _world_to_map(Vector3(0.0, 0.0, 23.0), csize)
	var tr_end: Vector2 = _world_to_map(Vector3(0.0, 0.0, -45.5), csize)
	_map_canvas.draw_line(tr_start, tr_end, Color(0.32, 0.36, 0.42, 0.85), 3.0)
	var sid_start: Vector2 = _world_to_map(Vector3(0.0, 0.0, -0.5), csize)
	var sid_end: Vector2 = _world_to_map(Vector3(3.4, 0.0, 3.8), csize)
	_map_canvas.draw_line(sid_start, sid_end, Color(0.45, 0.40, 0.32, 0.85), 2.5)

	# Live widened RE 47 train position (W=+-1.76m, Cab -8.0..-3.8, Car1 -3.8..+4.6, Rear +4.6..+13.0)
	var cab_tl: Vector2 = _world_to_map(Vector3(-1.76, 0.0, _map_train_z - 3.8), csize)
	var cab_br: Vector2 = _world_to_map(Vector3(1.76, 0.0, _map_train_z - 8.0), csize)
	var c1_tl: Vector2 = _world_to_map(Vector3(-1.76, 0.0, _map_train_z + 4.6), csize)
	var c1_br: Vector2 = _world_to_map(Vector3(1.76, 0.0, _map_train_z - 3.8), csize)
	var rc_tl: Vector2 = _world_to_map(Vector3(-1.76, 0.0, _map_train_z + 13.0), csize)
	var rc_br: Vector2 = _world_to_map(Vector3(1.76, 0.0, _map_train_z + 4.6), csize)
	_map_canvas.draw_rect(Rect2(rc_tl, rc_br - rc_tl), Color(0.18, 0.24, 0.32, 0.92), true)
	_map_canvas.draw_rect(Rect2(rc_tl, rc_br - rc_tl), Color(0.42, 0.52, 0.64, 0.90), false, 1.2)
	_map_canvas.draw_rect(Rect2(c1_tl, c1_br - c1_tl), Color(0.48, 0.16, 0.16, 0.95), true)
	_map_canvas.draw_rect(Rect2(c1_tl, c1_br - c1_tl), Color(0.76, 0.34, 0.30, 0.95), false, 1.4)
	_map_canvas.draw_rect(Rect2(cab_tl, cab_br - cab_tl), Color(0.58, 0.18, 0.18, 0.95), true)
	_map_canvas.draw_rect(Rect2(cab_tl, cab_br - cab_tl), Color(0.86, 0.42, 0.36, 0.95), false, 1.5)

	# Localized landmark labels synced with actual tunnel layout
	var font: Font = _map_canvas.get_theme_default_font()
	if font == null:
		font = ThemeDB.fallback_font
	if font:
		var lbl_col := Color(0.70, 0.75, 0.80, 0.90)
		_map_canvas.draw_string(font, _world_to_map(Vector3(-5.0, 0.0, 21.0), csize), tr("map_label_portal"), HORIZONTAL_ALIGNMENT_LEFT, -1, 12, lbl_col)
		var train_lbl_pos: Vector2 = _world_to_map(Vector3(-3.3, 0.0, _map_train_z + 1.5), csize)
		_map_canvas.draw_string(font, train_lbl_pos, tr("map_lbl_train"), HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color(0.92, 0.88, 0.84, 0.95))
		_map_canvas.draw_string(font, _world_to_map(Vector3(4.5, 0.0, -0.8), csize), tr("map_label_switch"), HORIZONTAL_ALIGNMENT_LEFT, -1, 12, lbl_col)
		_map_canvas.draw_string(font, _world_to_map(Vector3(4.7, 0.0, 5.8), csize), tr("map_label_side"), HORIZONTAL_ALIGNMENT_LEFT, -1, 12, lbl_col)
		_map_canvas.draw_string(font, _world_to_map(Vector3(-5.0, 0.0, -39.5), csize), tr("map_label_shaft"), HORIZONTAL_ALIGNMENT_LEFT, -1, 12, lbl_col)

	var colorblind: bool = bool(Settings.get_value("colorblind_markers", false))

	# Goal diamond
	if _map_has_goal:
		var gp: Vector2 = _world_to_map(_map_goal_pos, csize)
		var goal_col: Color = Color(0.20, 0.86, 1.0, 0.98) if colorblind else Color(0.95, 0.56, 0.18, 0.98)
		var g_pts := PackedVector2Array([
			gp + Vector2(0.0, -8.5),
			gp + Vector2(8.5, 0.0),
			gp + Vector2(0.0, 8.5),
			gp + Vector2(-8.5, 0.0),
		])
		_map_canvas.draw_colored_polygon(g_pts, goal_col)

	# Zombie threat dots
	var z_col: Color = Color(1.0, 0.62, 0.12, 0.98) if colorblind else Color(0.92, 0.26, 0.22, 0.95)
	for z_item in _map_zombies:
		var z_pos: Vector3 = Vector3.ZERO
		var z_valid: bool = false
		if z_item is Node3D:
			var zn: Node3D = z_item as Node3D
			if is_instance_valid(zn) and zn.visible:
				if zn is ZombieController and (zn as ZombieController).state == ZombieController.ZState.DEAD:
					continue
				z_pos = zn.global_position
				z_valid = true
		elif z_item is Vector3:
			z_pos = z_item as Vector3
			z_valid = true
		elif z_item is Dictionary:
			var zd: Dictionary = z_item as Dictionary
			if zd.has("pos"):
				z_pos = zd["pos"]
				z_valid = true
			elif zd.has("position"):
				z_pos = zd["position"]
				z_valid = true
		if z_valid:
			var zp: Vector2 = _world_to_map(z_pos, csize)
			if colorblind:
				var tri := PackedVector2Array([
					zp + Vector2(0.0, -6.5),
					zp + Vector2(6.0, 5.0),
					zp + Vector2(-6.0, 5.0),
				])
				_map_canvas.draw_colored_polygon(tri, z_col)
			else:
				_map_canvas.draw_circle(zp, 5.5, Color(0.04, 0.05, 0.07, 0.95))
				_map_canvas.draw_circle(zp, 4.2, z_col)

	# Lena companion dot
	if is_finite(_map_lena_pos.x) and is_finite(_map_lena_pos.z) and _map_lena_pos.length_squared() < 1e8:
		var lp: Vector2 = _world_to_map(_map_lena_pos, csize)
		_map_canvas.draw_circle(lp, 6.0, Color(0.04, 0.05, 0.07, 0.95))
		_map_canvas.draw_circle(lp, 4.5, Color(0.36, 0.80, 0.90, 0.98))

	# Player position + live heading cone/arrow
	var pp: Vector2 = _world_to_map(_map_player_pos, csize)
	var fwd_wx: float = -sin(_map_player_yaw)
	var fwd_wz: float = -cos(_map_player_yaw)
	var map_dir: Vector2 = Vector2(-fwd_wz, fwd_wx)
	if map_dir.length_squared() < 0.0001:
		map_dir = Vector2(1.0, 0.0)
	map_dir = map_dir.normalized()
	var map_perp: Vector2 = Vector2(-map_dir.y, map_dir.x)
	var p_arrow := PackedVector2Array([
		pp + map_dir * 10.0,
		pp - map_dir * 6.0 + map_perp * 6.0,
		pp - map_dir * 3.0,
		pp - map_dir * 6.0 - map_perp * 6.0,
	])
	_map_canvas.draw_circle(pp, 7.5, Color(0.04, 0.05, 0.07, 0.88))
	_map_canvas.draw_colored_polygon(p_arrow, Color(0.98, 0.94, 0.82, 1.0))


func _build_017_gameover() -> void:
	var r := _make_root("UI-WIN-017", true)
	var vb := _centered_panel(r, Vector2(540, 320))
	vb.add_child(_mk_title("gameover_title"))
	_go_reason = Label.new()
	_go_reason.autowrap_mode = TextServer.AUTOWRAP_WORD
	_go_reason.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_go_stats = Label.new()
	_go_stats.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vb.add_child(_go_reason)
	vb.add_child(_go_stats)
	vb.add_child(_mk_btn("btn_load_checkpoint", _on_gameover_load_checkpoint_pressed))
	vb.add_child(_mk_btn("btn_restart_chapter", _on_gameover_restart_pressed))
	vb.add_child(_mk_btn("btn_main_menu", _on_return_main_menu_pressed))


func _on_dlg_history_toggled() -> void:
	if _dlg_history_panel != null:
		_dlg_history_panel.visible = not _dlg_history_panel.visible


func _on_gameover_load_checkpoint_pressed() -> void:
	GameState.attempts += 1
	var d: Dictionary = SaveSystem.load_game("autosave")
	if d.is_empty():
		_mgr.start_new_game("level_01")
	else:
		SceneLoader.load_level(String(d.get("level_id", "level_01")))


func _on_gameover_restart_pressed() -> void:
	GameState.attempts += 1
	_mgr.start_new_game("level_01")


func _on_return_main_menu_pressed() -> void:
	_mgr.return_to_main_menu()


func _build_018_level_complete() -> void:
	var r := _make_root("UI-WIN-018", true)
	var vb := _centered_panel(r, Vector2(580, 340))
	vb.add_child(_mk_title("lvl_complete_title"))
	_lc_info = Label.new()
	_lc_info.autowrap_mode = TextServer.AUTOWRAP_WORD
	_lc_info.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vb.add_child(_lc_info)
	var saved_l := Label.new()
	saved_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	saved_l.add_theme_color_override("font_color", Color(0.76, 0.36, 0.20))
	_reg_txt(saved_l, "lvl_complete_saved")
	vb.add_child(saved_l)
	vb.add_child(_mk_btn("menu_chapters", _on_menu_chapters_pressed))
	vb.add_child(_mk_btn("menu_credits", _on_push_window.bind("UI-WIN-020")))
	vb.add_child(_mk_btn("btn_main_menu", _on_return_main_menu_pressed))


func _build_019_confirm() -> void:
	var r := _make_root("UI-WIN-019", true)
	var vb := _centered_panel(r, Vector2(460, 210))
	_conf_lbl = Label.new()
	_conf_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD
	_conf_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vb.add_child(_conf_lbl)
	var hb := HBoxContainer.new()
	hb.alignment = BoxContainer.ALIGNMENT_CENTER
	hb.add_theme_constant_override("separation", 16)
	# Default focus on safe Cancel option per script
	hb.add_child(_mk_btn("btn_cancel", func(): _mgr.confirm_cancel()))
	hb.add_child(_mk_btn("btn_confirm", func(): _mgr.confirm_accept()))
	vb.add_child(hb)


func _build_020_credits() -> void:
	var r := _make_root("UI-WIN-020", true)
	var vb := _centered_panel(r, Vector2(680, 480))
	vb.add_child(_mk_title("credits_title"))
	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(640, 340)
	var cl := Label.new()
	cl.autowrap_mode = TextServer.AUTOWRAP_WORD
	cl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_reg_txt(cl, "credits_body")
	scroll.add_child(cl)
	vb.add_child(scroll)
	vb.add_child(_mk_btn("btn_back", func(): _mgr.pop_window()))


func _build_021_tutorial() -> void:
	var r := _make_root("UI-WIN-021", false)
	var p := PanelContainer.new()
	p.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	p.offset_left = -420
	p.offset_top = -188
	p.offset_right = 420
	p.offset_bottom = -134
	_tut_lbl = Label.new()
	_tut_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_tut_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD
	_tut_lbl.add_theme_font_size_override("font_size", 16)
	p.add_child(_tut_lbl)
	r.add_child(p)


func _build_022_error() -> void:
	var r := _make_root("UI-WIN-022", true)
	var vb := _centered_panel(r, Vector2(520, 220))
	vb.add_child(_mk_title("err_title"))
	_err_lbl = Label.new()
	_err_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD
	_err_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vb.add_child(_err_lbl)
	vb.add_child(_mk_btn("btn_ok", func(): _mgr.pop_window()))


# --- Dynamic refreshers ---

func refresh_hud_health(hp: float, max_hp: float) -> void:
	if _hud_hp_bar:
		_hud_hp_bar.max_value = max_hp
		_hud_hp_bar.value = hp


func refresh_hud_battery(_on: bool, battery: float) -> void:
	if _hud_bat_box:
		_hud_bat_box.visible = true
	if _hud_bat_bar:
		_hud_bat_bar.value = battery


func set_interact_prompt(prompt_key: String, blocked_reason_key: String, vis: bool) -> void:
	if _hud_prompt_panel == null:
		return
	_hud_prompt_panel.visible = vis
	if vis:
		_hud_prompt_lbl.text = tr(prompt_key) if not prompt_key.is_empty() else ""
		_hud_prompt_blocked.text = tr(blocked_reason_key) if not blocked_reason_key.is_empty() else ""
		_hud_prompt_blocked.visible = not blocked_reason_key.is_empty()


func refresh_objectives(objs: Array[Dictionary]) -> void:
	var active_txt := ""
	if _obj_list:
		for c in _obj_list.get_children():
			c.queue_free()
	for o in objs:
		var st := String(o.get("status", "pending"))
		var prefix := "[✓] " if st == "done" else ("[>] " if st == "active" else "[ ] ")
		var line := prefix + tr(String(o.get("text_key", "")))
		if _obj_list:
			var l := Label.new()
			l.text = line
			l.autowrap_mode = TextServer.AUTOWRAP_WORD
			l.add_theme_font_size_override("font_size", 16)
			if st == "done":
				l.add_theme_color_override("font_color", Color(0.55, 0.62, 0.56))
			elif st == "active":
				l.add_theme_color_override("font_color", Color(0.95, 0.88, 0.76))
			_obj_list.add_child(l)
		if st == "active":
			active_txt = tr(String(o.get("text_key", "")))
	if _hud_obj_lbl:
		_hud_obj_lbl.text = active_txt
	if _hud_bird_obj:
		_hud_bird_obj.text = active_txt


func _portrait_for_id(char_id: String) -> Texture2D:
	match char_id:
		"AST-CHR-002":
			return load("res://assets/textures/ui/portrait_marek.png") as Texture2D
		"AST-CHR-003":
			return load("res://assets/textures/ui/portrait_lena.png") as Texture2D
		"AST-CHR-001":
			return load("res://assets/textures/ui/portrait_elias.png") as Texture2D
	return null


func refresh_roster(roster: Array) -> void:
	if _hud_roster_box:
		for c in _hud_roster_box.get_children():
			c.queue_free()
		for entry in roster:
			var p := PanelContainer.new()
			var hb := HBoxContainer.new()
			hb.add_theme_constant_override("separation", 8)
			var ptex: Texture2D = _portrait_for_id(String(entry.get("id", "")))
			if ptex:
				var tr_p := TextureRect.new()
				tr_p.texture = ptex
				tr_p.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
				tr_p.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
				tr_p.custom_minimum_size = Vector2(44, 44)
				hb.add_child(tr_p)
			var l := Label.new()
			l.add_theme_font_size_override("font_size", 15)
			l.text = "%s\n%d HP" % [tr(String(entry.get("name_key", ""))), int(entry.get("hp", 100))]
			if bool(entry.get("active", false)):
				l.add_theme_color_override("font_color", Color(0.90, 0.52, 0.28))
			hb.add_child(l)
			p.add_child(hb)
			_hud_roster_box.add_child(p)
	if _roster_list_box:
		for c in _roster_list_box.get_children():
			c.queue_free()
		for entry in roster:
			var row := HBoxContainer.new()
			row.add_theme_constant_override("separation", 10)
			var ptex: Texture2D = _portrait_for_id(String(entry.get("id", "")))
			if ptex:
				var tr_p := TextureRect.new()
				tr_p.texture = ptex
				tr_p.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
				tr_p.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
				tr_p.custom_minimum_size = Vector2(54, 54)
				row.add_child(tr_p)
			var b := Button.new()
			b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			var locked := bool(entry.get("locked", false))
			b.text = "%s — %s" % [tr(String(entry.get("name_key", ""))), tr("char_locked_l1") if locked else tr(String(entry.get("role_key", "")))]
			b.disabled = locked
			var idx := int(entry.get("index", 0))
			b.pressed.connect(_on_roster_switch_pressed.bind(idx))
			row.add_child(b)
			_roster_list_box.add_child(row)


func _on_roster_switch_pressed(idx: int) -> void:
	var sw: CharacterSwitchManager = _mgr.get_tree().get_first_node_in_group("character_switch") as CharacterSwitchManager
	if sw != null:
		sw.switch_to_index(idx)
	_mgr.hide_window("UI-WIN-011")


func refresh_inventory(items: Dictionary) -> void:
	if _inv_list_box == null:
		return
	for c in _inv_list_box.get_children():
		c.queue_free()
	if items.is_empty():
		var el := Label.new()
		el.text = tr("inv_empty")
		_inv_list_box.add_child(el)
		return
	for k in items.keys():
		var l := Label.new()
		l.text = "• %s × %d" % [tr("item_" + String(k)), int(items[k])]
		_inv_list_box.add_child(l)


func set_cutscene_skippable(skippable: bool) -> void:
	if _cut_skip_lbl:
		_cut_skip_lbl.visible = skippable
	if _cut_skip_bar:
		_cut_skip_bar.visible = skippable


func set_cutscene_subtitle(speaker: String, text_key: String) -> void:
	if _cut_speaker:
		_cut_speaker.text = tr("speaker_" + speaker) if not speaker.is_empty() else ""
	if _cut_text:
		_cut_text.text = tr(text_key) if not text_key.is_empty() else ""


func set_skip_progress(ratio: float) -> void:
	if _cut_skip_bar:
		_cut_skip_bar.value = ratio * 100.0


func show_dialogue(speaker: String, text_key: String, options: Array, history: Array[String]) -> void:
	if _dlg_speaker:
		_dlg_speaker.text = tr("speaker_" + speaker) if not speaker.is_empty() else ""
	if _dlg_text:
		_dlg_text.text = tr(text_key) if not text_key.is_empty() else ""
	if _dlg_history_text:
		_dlg_history_text.text = "\n".join(history.slice(max(0, history.size() - 8)))
	if _dlg_opts:
		for c in _dlg_opts.get_children():
			c.queue_free()
		for opt in options:
			var b := Button.new()
			b.text = tr(String(opt.get("label_key", "btn_ok")))
			var cb: Callable = opt.get("callback", Callable())
			b.pressed.connect(_on_dialogue_option_pressed.bind(cb))
			_dlg_opts.add_child(b)
		if options.is_empty():
			var ok_b := _mk_btn("btn_ok", _on_dialogue_close_pressed)
			_dlg_opts.add_child(ok_b)


func _on_dialogue_option_pressed(cb: Callable) -> void:
	AudioManager.play_ui("ui_click")
	EventBus.dialogue_closed.emit()
	if cb.is_valid():
		cb.call()


func _on_dialogue_close_pressed() -> void:
	EventBus.dialogue_closed.emit()


func show_tutorial(text_key: String) -> void:
	if _tut_lbl:
		_tut_lbl.text = tr(text_key)


func show_tutorial_raw(txt: String) -> void:
	if _tut_lbl:
		_tut_lbl.text = txt


func set_bird_selection(nm: String, detail: String) -> void:
	if _hud_bird_sel:
		_hud_bird_sel.text = "%s %s" % [nm, ("— " + detail) if not detail.is_empty() else ""]
	if _hud_bird_err:
		_hud_bird_err.text = ""


func show_bird_error(reason_key: String) -> void:
	if _hud_bird_err:
		_hud_bird_err.text = tr("hud_invalid_cmd") % tr(reason_key)


func set_barricade_status(bid: String, hp: float, max_hp: float, locked: bool) -> void:
	if _hud_bird_bar:
		_hud_bird_bar.text = "%s [%s]: %d/%d" % [tr("hud_barricade_hp"), bid, int(hp), int(max_hp)] + (" [LOCK]" if locked else "")


func set_gameover_info(reason_key: String) -> void:
	if _go_reason:
		_go_reason.text = tr(reason_key)
	if _go_stats:
		_go_stats.text = "%s: %ds  ·  %s: %d  ·  %s: %d" % [
			tr("gameover_stat_time"), int(GameState.play_time_sec),
			tr("gameover_stat_zombies"), GameState.attacks_fended,
			tr("gameover_stat_attempts"), GameState.attempts,
		]


func set_level_complete_info(summary: Dictionary) -> void:
	if _lc_info:
		_lc_info.text = "%s: %ds\n%s: %s\n%s: %d" % [
			tr("gameover_stat_time"), int(summary.get("time_sec", GameState.play_time_sec)),
			tr("lvl_complete_rescued"), String(summary.get("rescued", "Marek, Lena, Elias")),
			tr("gameover_stat_zombies"), int(summary.get("fended", GameState.attacks_fended)),
		]


func set_confirm_text(message_key: String) -> void:
	if _conf_lbl:
		_conf_lbl.text = tr(message_key)


func set_error_text(message_key: String, detail: String) -> void:
	if _err_lbl:
		_err_lbl.text = "%s\n(%s)" % [tr(message_key), detail]
