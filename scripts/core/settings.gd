extends Node
## SYS-020 Settings/Persistence & SYS-021 Localization (DE/EN CSV runtime loading).

const CONFIG_PATH := "user://settings.cfg"

var data: Dictionary = {
	"quality": "high",
	"fullscreen": false,
	"vsync": true,
	"render_scale": 1.0,
	"ssao": true,
	"ssil": false,
	"glow": true,
	"fog": true,
	"fov": 75.0,
	"cam_shake": true,
	"bus_master": 0.9,
	"bus_music": 0.65,
	"bus_ambience": 0.78,
	"bus_sfx": 0.88,
	"bus_voice": 0.95,
	"bus_ui": 0.75,
	"subtitles": true,
	"mono_audio": false,
	"night_mode": false,
	"sens_ego": 0.0028,
	"sens_bird": 1.0,
	"invert_y": false,
	"vibration": true,
	"language": "de",
	"difficulty": "normal",
	"subtitle_size": 22,
	"subtitle_bg": true,
	"hud_scale": 1.0,
	"show_markers": true,
	"show_tutorials": true,
	"blood_level": 1,  # 0=off, 1=low, 2=normal
	"hold_interact": false,
	"aim_assist": false,
	"flicker_reduce": false,
	"colorblind_markers": false,
}

var _translations_loaded: bool = false


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_load_csv_translations()
	load_settings()
	apply_all()


func _load_csv_translations() -> void:
	if _translations_loaded:
		return
	for loc in ["de", "en"]:
		var path := "res://localization/%s.csv" % loc
		if not FileAccess.file_exists(path):
			push_warning("Settings: Missing translation CSV %s" % path)
			continue
		var fa := FileAccess.open(path, FileAccess.READ)
		if fa == null:
			continue
		var tr_obj := Translation.new()
		tr_obj.locale = loc
		var first := true
		while not fa.eof_reached():
			var row := fa.get_csv_line(",")
			if first:
				first = false
				continue
			if row.size() >= 2 and not row[0].is_empty():
				var val := row[1].replace("\\n", "\n")
				tr_obj.add_message(StringName(row[0]), StringName(val))
		TranslationServer.add_translation(tr_obj)
	_translations_loaded = true


func load_settings() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(CONFIG_PATH) != OK:
		return
	for k in data.keys():
		if cfg.has_section_key("settings", k):
			data[k] = cfg.get_value("settings", k, data[k])


func save_settings() -> void:
	var cfg := ConfigFile.new()
	for k in data.keys():
		cfg.set_value("settings", k, data[k])
	cfg.save(CONFIG_PATH)


func set_value(key: String, value: Variant, apply_immediately: bool = true) -> void:
	data[key] = value
	if apply_immediately:
		apply_all()


func get_value(key: String, fallback: Variant = null) -> Variant:
	return data.get(key, fallback)


func apply_quality_preset(preset: String) -> void:
	data["quality"] = preset
	match preset:
		"high":
			data["render_scale"] = 1.0
			data["ssao"] = true
			data["ssil"] = true
			data["glow"] = true
			data["fog"] = true
		"medium":
			data["render_scale"] = 0.85
			data["ssao"] = true
			data["ssil"] = false
			data["glow"] = true
			data["fog"] = true
		"low":
			data["render_scale"] = 0.70
			data["ssao"] = false
			data["ssil"] = false
			data["glow"] = false
			data["fog"] = true
	apply_all()


func apply_all() -> void:
	# Locale
	var loc := String(data.get("language", "de"))
	if TranslationServer.get_locale() != loc:
		TranslationServer.set_locale(loc)
		EventBus.language_changed.emit(loc)
	# Difficulty sync
	GameState.difficulty = String(data.get("difficulty", "normal"))
	# Window / rendering
	if OS.has_feature("pc"):
		var want_full := bool(data.get("fullscreen", false))
		var cur_mode := DisplayServer.window_get_mode()
		if want_full and cur_mode != DisplayServer.WINDOW_MODE_FULLSCREEN:
			DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)
		elif not want_full and cur_mode == DisplayServer.WINDOW_MODE_FULLSCREEN:
			DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
		DisplayServer.window_set_vsync_mode(
			DisplayServer.VSYNC_ENABLED if bool(data.get("vsync", true)) else DisplayServer.VSYNC_DISABLED
		)
	var vp := get_viewport()
	if vp:
		vp.scaling_3d_scale = clampf(float(data.get("render_scale", 1.0)), 0.5, 1.0)
	# Audio buses
	_set_bus_linear("Master", float(data.get("bus_master", 0.9)))
	_set_bus_linear("Music", float(data.get("bus_music", 0.65)))
	_set_bus_linear("Ambience", float(data.get("bus_ambience", 0.78)))
	_set_bus_linear("SFX", float(data.get("bus_sfx", 0.88)))
	_set_bus_linear("Voice", float(data.get("bus_voice", 0.95)))
	_set_bus_linear("UI", float(data.get("bus_ui", 0.75)))
	EventBus.settings_applied.emit()


func _set_bus_linear(bus_name: String, lin: float) -> void:
	var idx := AudioServer.get_bus_index(bus_name)
	if idx < 0:
		return
	var clamped := clampf(lin, 0.0, 1.0)
	AudioServer.set_bus_mute(idx, clamped <= 0.001)
	AudioServer.set_bus_volume_db(idx, linear_to_db(maxf(clamped, 0.001)))


func reset_defaults() -> void:
	data = {
		"quality": "high",
		"fullscreen": false,
		"vsync": true,
		"render_scale": 1.0,
		"ssao": true,
		"ssil": false,
		"glow": true,
		"fog": true,
		"fov": 75.0,
		"cam_shake": true,
		"bus_master": 0.9,
		"bus_music": 0.65,
		"bus_ambience": 0.78,
		"bus_sfx": 0.88,
		"bus_voice": 0.95,
		"bus_ui": 0.75,
		"subtitles": true,
		"mono_audio": false,
		"night_mode": false,
		"sens_ego": 0.0028,
		"sens_bird": 1.0,
		"invert_y": false,
		"vibration": true,
		"language": "de",
		"difficulty": "normal",
		"subtitle_size": 22,
		"subtitle_bg": true,
		"hud_scale": 1.0,
		"show_markers": true,
		"show_tutorials": true,
		"blood_level": 1,
		"hold_interact": false,
		"aim_assist": false,
		"flicker_reduce": false,
		"colorblind_markers": false,
	}
	apply_all()
	save_settings()
