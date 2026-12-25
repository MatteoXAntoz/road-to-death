extends Node
## SYS-018 Audio Manager: Music crossfades, seamless ambience loops, pooled 3D SFX, UI SFX, ducking.

var _music_a: AudioStreamPlayer
var _music_b: AudioStreamPlayer
var _active_music: AudioStreamPlayer
var _amb_players: Dictionary = {}
var _ui_pool: Array[AudioStreamPlayer] = []
var _sfx_2d_pool: Array[AudioStreamPlayer] = []
var _sfx_3d_pool: Array[AudioStreamPlayer3D] = []
var _stream_cache: Dictionary = {}
var _current_music_name: String = ""


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_music_a = AudioStreamPlayer.new()
	_music_a.bus = &"Music"
	_music_b = AudioStreamPlayer.new()
	_music_b.bus = &"Music"
	add_child(_music_a)
	add_child(_music_b)
	_active_music = _music_a

	for _i in range(6):
		var p := AudioStreamPlayer.new()
		p.bus = &"UI"
		add_child(p)
		_ui_pool.append(p)
	for _i in range(8):
		var s := AudioStreamPlayer.new()
		s.bus = &"SFX"
		add_child(s)
		_sfx_2d_pool.append(s)
	for _i in range(16):
		var s3 := AudioStreamPlayer3D.new()
		s3.bus = &"SFX"
		s3.unit_size = 6.0
		s3.max_distance = 45.0
		add_child(s3)
		_sfx_3d_pool.append(s3)


func _load_stream(res_path: String, force_loop: bool = false) -> AudioStream:
	if _stream_cache.has(res_path):
		var cached: AudioStream = _stream_cache[res_path]
		if force_loop and cached is AudioStreamWAV:
			_enable_wav_loop(cached as AudioStreamWAV)
		return cached
	if not ResourceLoader.exists(res_path):
		return null
	var res := ResourceLoader.load(res_path)
	if res is AudioStream:
		if force_loop and res is AudioStreamWAV:
			_enable_wav_loop(res as AudioStreamWAV)
		_stream_cache[res_path] = res
		return res
	return null


func _enable_wav_loop(wav: AudioStreamWAV) -> void:
	wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
	var bytes_per_sample := 2
	var channels := 2 if wav.stereo else 1
	var total_samples := int(wav.data.size() / max(1, bytes_per_sample * channels))
	if total_samples > 1:
		wav.loop_begin = 0
		wav.loop_end = total_samples


func play_music(track_name: String, fade_time: float = 1.4, loop: bool = true) -> void:
	if track_name == _current_music_name and _active_music.playing:
		return
	var stream := _load_stream("res://assets/audio/music/%s.wav" % track_name, loop)
	if stream == null:
		return
	_current_music_name = track_name
	var next_p := _music_b if _active_music == _music_a else _music_a
	var prev_p := _active_music
	_active_music = next_p
	next_p.stream = stream
	next_p.volume_db = -30.0
	next_p.play()
	var tw := create_tween()
	tw.set_parallel(true)
	tw.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	tw.tween_property(next_p, "volume_db", 0.0, fade_time)
	if prev_p.playing:
		tw.tween_property(prev_p, "volume_db", -40.0, fade_time)
		tw.chain().tween_callback(prev_p.stop)


func stop_music(fade_time: float = 0.8) -> void:
	_current_music_name = ""
	if not _active_music.playing:
		return
	var p := _active_music
	var tw := create_tween()
	tw.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	tw.tween_property(p, "volume_db", -40.0, fade_time)
	tw.tween_callback(p.stop)


func set_ambience(amb_name: String, active: bool, vol_db: float = -4.0) -> void:
	var p: AudioStreamPlayer = _amb_players.get(amb_name)
	if active:
		if p == null:
			var stream := _load_stream("res://assets/audio/ambience/%s.wav" % amb_name, true)
			if stream == null:
				return
			p = AudioStreamPlayer.new()
			p.bus = &"Ambience"
			p.stream = stream
			add_child(p)
			_amb_players[amb_name] = p
		p.volume_db = vol_db
		if not p.playing:
			p.play()
	else:
		if p != null and p.playing:
			p.stop()


func stop_all_ambience() -> void:
	for k in _amb_players.keys():
		var p: AudioStreamPlayer = _amb_players[k]
		if p != null and p.playing:
			p.stop()


func play_sfx(sfx_name: String, vol_db: float = 0.0, pitch: float = 1.0) -> void:
	var stream := _load_stream("res://assets/audio/sfx/%s.wav" % sfx_name, false)
	if stream == null:
		return
	for p in _sfx_2d_pool:
		if not p.playing:
			p.stream = stream
			p.volume_db = vol_db
			p.pitch_scale = pitch
			p.play()
			return
	_sfx_2d_pool[0].stream = stream
	_sfx_2d_pool[0].volume_db = vol_db
	_sfx_2d_pool[0].pitch_scale = pitch
	_sfx_2d_pool[0].play()


func play_sfx_3d(sfx_name: String, world_pos: Vector3, vol_db: float = 0.0, pitch: float = 1.0, max_dist: float = 35.0) -> void:
	var stream := _load_stream("res://assets/audio/sfx/%s.wav" % sfx_name, false)
	if stream == null:
		return
	for p in _sfx_3d_pool:
		if not p.playing:
			p.global_position = world_pos
			p.stream = stream
			p.volume_db = vol_db
			p.pitch_scale = pitch
			p.max_distance = max_dist
			p.play()
			return


func play_ui(ui_name: String, vol_db: float = -2.0) -> void:
	var stream := _load_stream("res://assets/audio/ui/%s.wav" % ui_name, false)
	if stream == null:
		return
	for p in _ui_pool:
		if not p.playing:
			p.stream = stream
			p.volume_db = vol_db
			p.play()
			return
	_ui_pool[0].stream = stream
	_ui_pool[0].play()


func set_ducking(duck: bool) -> void:
	var idx := AudioServer.get_bus_index("Music")
	if idx >= 0:
		var base := clampf(float(Settings.get_value("bus_music", 0.65)), 0.001, 1.0)
		AudioServer.set_bus_volume_db(idx, linear_to_db(base * (0.45 if duck else 1.0)))
