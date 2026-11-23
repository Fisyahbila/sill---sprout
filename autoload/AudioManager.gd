extends Node

## Pengatur BGM Pagi/Malam (dengan crossfade) dan pemutar SFX.

const CROSSFADE_DURATION: float = 2.0
const SILENT_DB: float = -60.0

var bgm_day_player: AudioStreamPlayer
var bgm_night_player: AudioStreamPlayer
var sfx_player: AudioStreamPlayer

var bgm_volume_linear: float = 0.8
var sfx_volume_linear: float = 0.8
var bgm_muted: bool = false
var sfx_muted: bool = false

var _crossfade_tween: Tween = null
var _sfx_streams: Dictionary = {}

func _ready() -> void:
	bgm_day_player = AudioStreamPlayer.new()
	bgm_day_player.name = "BGMDayPlayer"
	add_child(bgm_day_player)
	
	bgm_night_player = AudioStreamPlayer.new()
	bgm_night_player.name = "BGMNightPlayer"
	add_child(bgm_night_player)
	
	sfx_player = AudioStreamPlayer.new()
	sfx_player.name = "SFXPlayer"
	add_child(sfx_player)
	
	_try_load_audio_assets()
	
	if not GameState.time_phase_changed.is_connected(_on_time_phase_changed):
		GameState.time_phase_changed.connect(_on_time_phase_changed)
	
	SaveManager.apply_saved_audio_settings()
	_apply_initial_bgm_state()

func _try_load_audio_assets() -> void:
	var day_bgm_path: String = "res://assets/audio/bgm/bgm_day.ogg"
	var night_bgm_path: String = "res://assets/audio/bgm/bgm_night.ogg"
	
	if ResourceLoader.exists(day_bgm_path):
		bgm_day_player.stream = load(day_bgm_path)
	if ResourceLoader.exists(night_bgm_path):
		bgm_night_player.stream = load(night_bgm_path)
	
	var sfx_paths: Dictionary = {
		"slide": "res://assets/audio/sfx/wood_slide.wav",
		"dewdrop": "res://assets/audio/sfx/water_drop.wav",
		"chime": "res://assets/audio/sfx/petal_chime.wav"
	}
	for key: String in sfx_paths.keys():
		var path: String = sfx_paths[key]
		if ResourceLoader.exists(path):
			_sfx_streams[key] = load(path)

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
	
	var target_db: float = _get_target_bgm_db()
	_crossfade_tween = create_tween().set_parallel(true)
	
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
	sfx_player.stream = _sfx_streams[sfx_name]
	sfx_player.volume_db = _get_target_sfx_db()
	sfx_player.play()

func set_bgm_volume(linear_value: float) -> void:
	bgm_volume_linear = clampf(linear_value, 0.0, 1.0)
	_refresh_bgm_volumes()

func set_sfx_volume(linear_value: float) -> void:
	sfx_volume_linear = clampf(linear_value, 0.0, 1.0)
	sfx_player.volume_db = _get_target_sfx_db()

func set_bgm_muted(muted: bool) -> void:
	bgm_muted = muted
	_refresh_bgm_volumes()

func set_sfx_muted(muted: bool) -> void:
	sfx_muted = muted
	sfx_player.volume_db = _get_target_sfx_db()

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
