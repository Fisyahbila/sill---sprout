extends Node

## Pengatur BGM Pagi/Malam (dengan crossfade & auto-looping) serta pemutar SFX.

const CROSSFADE_DURATION: float = 2.4
const SILENT_DB: float = -60.0

var bgm_day_player: AudioStreamPlayer
var bgm_night_player: AudioStreamPlayer
var sfx_player: AudioStreamPlayer
var ui_sfx_player: AudioStreamPlayer

var bgm_volume_linear: float = 0.8
var sfx_volume_linear: float = 0.8
var bgm_muted: bool = false
var sfx_muted: bool = false

var _crossfade_tween: Tween = null
var _sfx_streams: Dictionary = {}

func _ready() -> void:
	bgm_day_player = AudioStreamPlayer.new()
	bgm_day_player.name = "BGMDayPlayer"
	bgm_day_player.finished.connect(func() -> void:
		if bgm_day_player.stream != null:
			bgm_day_player.play()
	)
	add_child(bgm_day_player)
	
	bgm_night_player = AudioStreamPlayer.new()
	bgm_night_player.name = "BGMNightPlayer"
	bgm_night_player.finished.connect(func() -> void:
		if bgm_night_player.stream != null:
			bgm_night_player.play()
	)
	add_child(bgm_night_player)
	
	sfx_player = AudioStreamPlayer.new()
	sfx_player.name = "SFXPlayer"
	add_child(sfx_player)
	
	ui_sfx_player = AudioStreamPlayer.new()
	ui_sfx_player.name = "UISFXPlayer"
	add_child(ui_sfx_player)
	
	_try_load_audio_assets()
	
	if not GameState.time_phase_changed.is_connected(_on_time_phase_changed):
		GameState.time_phase_changed.connect(_on_time_phase_changed)
	
	SaveManager.apply_saved_audio_settings()
	_apply_initial_bgm_state()

func _load_first_available_stream(candidates: Array[String], enable_loop: bool = false) -> AudioStream:
	for path: String in candidates:
		if ResourceLoader.exists(path):
			var stream: AudioStream = load(path) as AudioStream
			if stream != null:
				if enable_loop:
					_enable_stream_loop(stream)
				return stream
	return null

func _enable_stream_loop(stream: AudioStream) -> void:
	if stream is AudioStreamWAV:
		var wav: AudioStreamWAV = stream as AudioStreamWAV
		wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
		if wav.loop_end <= 0 and wav.mix_rate > 0:
			var len_sec: float = wav.get_length()
			if len_sec > 0.0:
				wav.loop_begin = 0
				wav.loop_end = int(len_sec * float(wav.mix_rate))
	elif stream is AudioStreamOggVorbis:
		(stream as AudioStreamOggVorbis).loop = true

func _try_load_audio_assets() -> void:
	bgm_day_player.stream = _load_first_available_stream([
		"res://assets/audio/bgm/bgm_day.ogg",
		"res://assets/audio/bgm/bgm_day.wav"
	], true)
	
	bgm_night_player.stream = _load_first_available_stream([
		"res://assets/audio/bgm/bgm_night.ogg",
		"res://assets/audio/bgm/bgm_night.wav"
	], true)
	
	var sfx_candidates: Dictionary = {
		"slide": ["res://assets/audio/sfx/sfx_tile_slide.wav", "res://assets/audio/sfx/wood_slide.wav"],
		"tile_slide": ["res://assets/audio/sfx/sfx_tile_slide.wav", "res://assets/audio/sfx/wood_slide.wav"],
		"dewdrop": ["res://assets/audio/sfx/sfx_dewdrop.wav", "res://assets/audio/sfx/water_drop.wav"],
		"chime": ["res://assets/audio/sfx/sfx_petal_chime.wav", "res://assets/audio/sfx/petal_chime.wav"],
		"petal_chime": ["res://assets/audio/sfx/sfx_petal_chime.wav", "res://assets/audio/sfx/petal_chime.wav"],
		"bloom": ["res://assets/audio/sfx/sfx_bloom.wav", "res://assets/audio/sfx/sfx_petal_chime.wav"],
		"ui_click": ["res://assets/audio/sfx/sfx_ui_click.wav", "res://assets/audio/sfx/sfx_tile_slide.wav"]
	}
	for key: String in sfx_candidates.keys():
		var list_paths: Array[String] = []
		for p: Variant in sfx_candidates[key]:
			list_paths.append(str(p))
		var loaded_sfx: AudioStream = _load_first_available_stream(list_paths, false)
		if loaded_sfx != null:
			_sfx_streams[key] = loaded_sfx

func _get_target_bgm_db() -> float:
	if bgm_muted or bgm_volume_linear <= 0.001:
		return SILENT_DB
	return linear_to_db(bgm_volume_linear)

func _get_target_sfx_db() -> float:
	if sfx_muted or sfx_volume_linear <= 0.001:
		return SILENT_DB
	return linear_to_db(sfx_volume_linear)

func _apply_initial_bgm_state() -> void:
	var target_db: float = _get_target_bgm_db()
	if GameState.is_day:
		bgm_day_player.volume_db = target_db
		bgm_night_player.volume_db = SILENT_DB
	else:
		bgm_day_player.volume_db = SILENT_DB
		bgm_night_player.volume_db = target_db
	
	if bgm_day_player.stream != null and not bgm_day_player.playing:
		bgm_day_player.play()
	if bgm_night_player.stream != null and not bgm_night_player.playing:
		bgm_night_player.play()

func _on_time_phase_changed(is_day: bool) -> void:
	if _crossfade_tween != null and _crossfade_tween.is_valid():
		_crossfade_tween.kill()
	
	if bgm_day_player.stream != null and not bgm_day_player.playing:
		bgm_day_player.play()
	if bgm_night_player.stream != null and not bgm_night_player.playing:
		bgm_night_player.play()
	
	var target_db: float = _get_target_bgm_db()
	_crossfade_tween = create_tween().set_parallel(true).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	
	if is_day:
		_crossfade_tween.tween_property(bgm_day_player, "volume_db", target_db, CROSSFADE_DURATION)
		_crossfade_tween.tween_property(bgm_night_player, "volume_db", SILENT_DB, CROSSFADE_DURATION)
	else:
		_crossfade_tween.tween_property(bgm_day_player, "volume_db", SILENT_DB, CROSSFADE_DURATION)
		_crossfade_tween.tween_property(bgm_night_player, "volume_db", target_db, CROSSFADE_DURATION)

func play_sfx(sfx_name: String) -> void:
	if sfx_muted or sfx_volume_linear <= 0.001:
		return
	if not _sfx_streams.has(sfx_name):
		return
	var target_player: AudioStreamPlayer = ui_sfx_player if sfx_name == "ui_click" else sfx_player
	target_player.stream = _sfx_streams[sfx_name]
	target_player.volume_db = _get_target_sfx_db()
	target_player.play()

func set_bgm_volume(linear_value: float) -> void:
	bgm_volume_linear = clampf(linear_value, 0.0, 1.0)
	_refresh_bgm_volumes()

func set_sfx_volume(linear_value: float) -> void:
	sfx_volume_linear = clampf(linear_value, 0.0, 1.0)
	var db: float = _get_target_sfx_db()
	sfx_player.volume_db = db
	ui_sfx_player.volume_db = db

func set_bgm_muted(muted: bool) -> void:
	bgm_muted = muted
	_refresh_bgm_volumes()

func set_sfx_muted(muted: bool) -> void:
	sfx_muted = muted
	var db: float = _get_target_sfx_db()
	sfx_player.volume_db = db
	ui_sfx_player.volume_db = db

func _refresh_bgm_volumes() -> void:
	if _crossfade_tween != null and _crossfade_tween.is_valid():
		_crossfade_tween.kill()
	var target_db: float = _get_target_bgm_db()
	if GameState.is_day:
		bgm_day_player.volume_db = target_db
		bgm_night_player.volume_db = SILENT_DB
	else:
		bgm_day_player.volume_db = SILENT_DB
		bgm_night_player.volume_db = target_db
