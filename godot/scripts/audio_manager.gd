extends Node
class_name AudioManager

var _sfx_streams: Dictionary = {}
var _sfx_pool: Array[AudioStreamPlayer] = []
var _pool_idx: int = 0
var _inhale_player: AudioStreamPlayer
var _music_players: Dictionary = {}
var _ambience_player: AudioStreamPlayer

var music_muted: bool = false
var music_volume: float = 0.78
var sfx_volume: float = 0.90
var _active_track: String = "menu"

var _combo_pitch_step: int = 0
var _combo_reset_timer: float = 0.0


func _load_audio(base_name: String, loop_stream: bool = false) -> AudioStream:
	var mp3_path := "res://assets/audio/%s.mp3" % base_name
	var wav_path := "res://assets/audio/%s.wav" % base_name
	var stream: AudioStream = null
	if ResourceLoader.exists(mp3_path):
		stream = load(mp3_path)
	elif ResourceLoader.exists(wav_path):
		stream = load(wav_path)
	if stream and loop_stream:
		if stream is AudioStreamMP3:
			(stream as AudioStreamMP3).loop = true
		elif stream is AudioStreamWAV:
			var ws := stream as AudioStreamWAV
			ws.loop_mode = AudioStreamWAV.LOOP_FORWARD
			ws.loop_begin = 0
			ws.loop_end = int(ws.get_length() * ws.mix_rate)
	return stream


func _ready() -> void:
	var names := [
		"gulp", "gulp_big", "jump", "flutter", "spit", "dash_roll",
		"tier_up", "victory", "hole_fall", "hole_launch",
		"ui_click", "critter_hop", "land_thump", "footstep",
		"fire_whoosh", "ice_chime", "spark_zap", "ability_get",
		"hurt_boing", "boss_stomp"
	]
	for n in names:
		var s := _load_audio(n, false)
		if s:
			_sfx_streams[n] = s

	for i in range(14):
		var p := AudioStreamPlayer.new()
		add_child(p)
		_sfx_pool.append(p)

	_inhale_player = AudioStreamPlayer.new()
	_inhale_player.stream = _load_audio("inhale_loop", true)
	add_child(_inhale_player)

	for mode_key in [["menu", "menu_music"], ["village", "village_music"], ["candy", "candy_music"], ["tropical", "tropical_music"]]:
		var mp := AudioStreamPlayer.new()
		var st := _load_audio(mode_key[1], true)
		if not st:
			st = _load_audio("village_music", true)
		mp.stream = st
		mp.volume_db = -80.0
		add_child(mp)
		_music_players[mode_key[0]] = mp

	_ambience_player = AudioStreamPlayer.new()
	_ambience_player.stream = _load_audio("village_ambience", true)
	add_child(_ambience_player)

	apply_volumes(music_volume, sfx_volume)
	play_music_mode("menu")


func _lin_to_db(v: float, base_db: float) -> float:
	if v <= 0.005:
		return -80.0
	return base_db + linear_to_db(v)


func apply_volumes(m_vol: float, s_vol: float) -> void:
	music_volume = clampf(m_vol, 0.0, 1.0)
	sfx_volume = clampf(s_vol, 0.0, 1.0)
	var eff_m := 0.0 if music_muted else music_volume
	for k in _music_players.keys():
		var mp: AudioStreamPlayer = _music_players[k]
		mp.volume_db = _lin_to_db(eff_m, -9.0) if k == _active_track else -80.0
	if _ambience_player:
		_ambience_player.volume_db = _lin_to_db(eff_m * 0.65, -17.0)
	if _inhale_player:
		_inhale_player.volume_db = _lin_to_db(sfx_volume, -7.0)


func play_music_mode(mode: String) -> void:
	if not _music_players.has(mode):
		mode = "village"
	_active_track = mode
	if _ambience_player and _ambience_player.stream and not _ambience_player.playing:
		_ambience_player.play()

	var eff_m := 0.0 if music_muted else music_volume
	var tw := create_tween().set_parallel(true)
	for k in _music_players.keys():
		var mp: AudioStreamPlayer = _music_players[k]
		if k == mode:
			if mp.stream and not mp.playing:
				mp.volume_db = -40.0
				mp.play()
			tw.tween_property(mp, "volume_db", _lin_to_db(eff_m, -9.0), 0.75)
		elif mp.playing:
			tw.tween_property(mp, "volume_db", -80.0, 0.75)
	tw.chain().tween_callback(func():
		for k2 in _music_players.keys():
			if k2 != _active_track:
				var mp2: AudioStreamPlayer = _music_players[k2]
				if mp2.playing:
					mp2.stop()
	)


func _process(delta: float) -> void:
	if _combo_reset_timer > 0.0:
		_combo_reset_timer -= delta
		if _combo_reset_timer <= 0.0:
			_combo_pitch_step = 0


func play_sfx(name: String, pitch: float = 1.0, vol_db: float = -3.0) -> void:
	if sfx_volume <= 0.005 or not _sfx_streams.has(name):
		return
	var p := _sfx_pool[_pool_idx]
	_pool_idx = (_pool_idx + 1) % _sfx_pool.size()
	p.stream = _sfx_streams[name]
	p.pitch_scale = clampf(pitch, 0.55, 1.85)
	p.volume_db = _lin_to_db(sfx_volume, vol_db)
	p.play()


func play_gulp(is_big: bool) -> void:
	var pitch := 1.0 + float(mini(_combo_pitch_step, 8)) * 0.048
	_combo_pitch_step += 1
	_combo_reset_timer = 1.45
	play_sfx("gulp_big" if is_big else "gulp", pitch, -1.5 if is_big else -3.0)


func play_ui_click(pitch: float = 1.0) -> void:
	play_sfx("ui_click", pitch, -5.0)


func set_inhaling(active: bool, scale_factor: float = 1.0) -> void:
	if not _inhale_player or not _inhale_player.stream:
		return
	if active and sfx_volume > 0.005:
		_inhale_player.pitch_scale = clampf(1.06 - (scale_factor - 1.0) * 0.11, 0.72, 1.15)
		_inhale_player.volume_db = _lin_to_db(sfx_volume, -7.0)
		if not _inhale_player.playing:
			_inhale_player.play()
	else:
		if _inhale_player.playing:
			_inhale_player.stop()


func toggle_music() -> bool:
	music_muted = not music_muted
	apply_volumes(music_volume, sfx_volume)
	return not music_muted
