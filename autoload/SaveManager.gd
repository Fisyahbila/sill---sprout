extends Node

## Sistem Auto-Save, Load, & Reset Progres ke user://sill_and_sprout_save.json

const SAVE_FILE_PATH: String = "user://sill_and_sprout_save.json"

var _cached_bgm_volume: float = 0.8
var _cached_sfx_volume: float = 0.8
var _cached_bgm_muted: bool = false
var _cached_sfx_muted: bool = false

func _ready() -> void:
	load_game()

func save_game() -> void:
	var save_data: Dictionary = {
		"dewdrops": GameState.dewdrops,
		"petals": GameState.petals,
		"seedlings_ready": GameState.seedlings_ready,
		"rain_clouds": GameState.rain_clouds,
		"full_suns": GameState.full_suns,
		"owned_pots": GameState.owned_pots,
		"nursery_grid": GameState.nursery_grid,
		"weather_grid": GameState.weather_grid,
		"window_slots": GameState.window_slots,
		"unlocked_plants": GameState.unlocked_plants,
		"unlocked_pots": GameState.unlocked_pots,
		"milestone_shown": GameState.milestone_shown,
		"cycle_timer": GameState.cycle_timer,
		"is_day": GameState.is_day,
		"bgm_volume_linear": AudioManager.bgm_volume_linear if AudioManager != null else _cached_bgm_volume,
		"sfx_volume_linear": AudioManager.sfx_volume_linear if AudioManager != null else _cached_sfx_volume,
		"bgm_muted": AudioManager.bgm_muted if AudioManager != null else _cached_bgm_muted,
		"sfx_muted": AudioManager.sfx_muted if AudioManager != null else _cached_sfx_muted
	}
	
	var json_str: String = JSON.stringify(save_data, "\t")
	var file: FileAccess = FileAccess.open(SAVE_FILE_PATH, FileAccess.WRITE)
	if file != null:
		file.store_string(json_str)
		file.close()

func load_game() -> void:
	if not FileAccess.file_exists(SAVE_FILE_PATH):
		GameState.initialize_default_state()
		save_game()
		GameState.emit_all_updates()
		return
	
	var file: FileAccess = FileAccess.open(SAVE_FILE_PATH, FileAccess.READ)
	if file == null:
		GameState.initialize_default_state()
		GameState.emit_all_updates()
		return
	
	var content: String = file.get_as_text()
	file.close()
	
	var json: JSON = JSON.new()
	var err: Error = json.parse(content)
	if err != OK or typeof(json.data) != TYPE_DICTIONARY:
		GameState.initialize_default_state()
		GameState.emit_all_updates()
		return
	
	var data: Dictionary = json.data
	GameState.initialize_default_state()
	
	GameState.dewdrops = int(data.get("dewdrops", 0))
	GameState.petals = int(data.get("petals", 0))
	GameState.seedlings_ready = int(data.get("seedlings_ready", 0))
	GameState.rain_clouds = int(data.get("rain_clouds", 0))
	GameState.full_suns = int(data.get("full_suns", 0))
	
	var loaded_pots: Variant = data.get("owned_pots", {})
	if typeof(loaded_pots) == TYPE_DICTIONARY:
		for pot_id: String in GameDatabase.POT_ORDER:
			var default_val: int = 5 if pot_id == "terracotta" else 0
			GameState.owned_pots[pot_id] = int(loaded_pots.get(pot_id, default_val))
	
	var loaded_nursery: Variant = data.get("nursery_grid", [])
	if typeof(loaded_nursery) == TYPE_ARRAY and loaded_nursery.size() == GameState.GRID_SIZE:
		for r in range(GameState.GRID_SIZE):
			var row: Variant = loaded_nursery[r]
			if typeof(row) == TYPE_ARRAY and row.size() == GameState.GRID_SIZE:
				for c in range(GameState.GRID_SIZE):
					GameState.nursery_grid[r][c] = int(row[c])
	
	var loaded_weather: Variant = data.get("weather_grid", [])
	if typeof(loaded_weather) == TYPE_ARRAY and loaded_weather.size() == GameState.GRID_SIZE:
		for r in range(GameState.GRID_SIZE):
			var row: Variant = loaded_weather[r]
			if typeof(row) == TYPE_ARRAY and row.size() == GameState.GRID_SIZE:
				for c in range(GameState.GRID_SIZE):
					var cell: Variant = row[c]
					if typeof(cell) == TYPE_DICTIONARY:
						GameState.weather_grid[r][c] = {
							"type": str(cell.get("type", "")),
							"level": int(cell.get("level", 0))
						}
	
	var loaded_slots: Variant = data.get("window_slots", [])
	if typeof(loaded_slots) == TYPE_ARRAY and loaded_slots.size() == GameState.WINDOW_SLOT_COUNT:
		for i in range(GameState.WINDOW_SLOT_COUNT):
			var slot: Variant = loaded_slots[i]
			if typeof(slot) == TYPE_DICTIONARY:
				GameState.window_slots[i] = {
					"pot_id": str(slot.get("pot_id", "")),
					"plant_species": str(slot.get("plant_species", "")),
					"water_given": int(slot.get("water_given", 0)),
					"sun_given": int(slot.get("sun_given", 0)),
					"is_bloomed": bool(slot.get("is_bloomed", false))
				}
	
	GameState.unlocked_plants.clear()
	var loaded_unlocked_plants: Variant = data.get("unlocked_plants", [])
	if typeof(loaded_unlocked_plants) == TYPE_ARRAY:
		for item: Variant in loaded_unlocked_plants:
			var s_id: String = str(item)
			if not GameState.unlocked_plants.has(s_id):
				GameState.unlocked_plants.append(s_id)
	
	GameState.unlocked_pots.clear()
	var loaded_unlocked_pots: Variant = data.get("unlocked_pots", ["terracotta"])
	if typeof(loaded_unlocked_pots) == TYPE_ARRAY:
		for item: Variant in loaded_unlocked_pots:
			var p_id: String = str(item)
			if not GameState.unlocked_pots.has(p_id):
				GameState.unlocked_pots.append(p_id)
	if not GameState.unlocked_pots.has("terracotta"):
		GameState.unlocked_pots.append("terracotta")
	
	GameState.milestone_shown = bool(data.get("milestone_shown", false))
	GameState.cycle_timer = float(data.get("cycle_timer", 0.0))
	GameState.is_day = GameState.cycle_timer < GameState.DAY_DURATION
	
	_cached_bgm_volume = float(data.get("bgm_volume_linear", 0.8))
	_cached_sfx_volume = float(data.get("sfx_volume_linear", 0.8))
	_cached_bgm_muted = bool(data.get("bgm_muted", false))
	_cached_sfx_muted = bool(data.get("sfx_muted", false))
	apply_saved_audio_settings()
	
	GameState.emit_all_updates()

func apply_saved_audio_settings() -> void:
	if AudioManager != null and AudioManager.is_node_ready():
		AudioManager.set_bgm_volume(_cached_bgm_volume)
		AudioManager.set_sfx_volume(_cached_sfx_volume)
		AudioManager.set_bgm_muted(_cached_bgm_muted)
		AudioManager.set_sfx_muted(_cached_sfx_muted)

func reset_all_progress() -> void:
	if FileAccess.file_exists(SAVE_FILE_PATH):
		DirAccess.remove_absolute(SAVE_FILE_PATH)
	GameState.initialize_default_state()
	save_game()
	GameState.emit_all_updates()
