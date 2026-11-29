extends Node

## Pusat data permainan (Single Source of Truth) & timer siklus waktu global.

signal time_phase_changed(is_day: bool)
signal inventory_updated()
signal window_slots_updated()
signal catalog_updated()
signal milestone_completed()

const CYCLE_DURATION: float = 240.0
const DAY_DURATION: float = 120.0
const GRID_SIZE: int = 5
const WINDOW_SLOT_COUNT: int = 5

# Inventory & Ekonomi
var dewdrops: int = 0
var petals: int = 0
var seedlings_ready: int = 0
var rain_clouds: int = 0
var full_suns: int = 0
var owned_pots: Dictionary = {}

# State Grid 2048 (5x5)
# nursery_grid menyimpan int (0 jika kosong, atau 2, 4, 8, 16, 32, 64)
var nursery_grid: Array = []
# weather_grid menyimpan Dictionary {"type": "water"|"sun"|"", "level": int} atau null/kosong
var weather_grid: Array = []

# State Ambang Jendela (5 Slot Pot)
var window_slots: Array = []

# State Katalog & Milestone
var unlocked_plants: Array[String] = []
var unlocked_pots: Array[String] = []
var milestone_shown: bool = false

# Siklus Waktu Global
var cycle_timer: float = 0.0
var is_day: bool = true

func _ready() -> void:
	randomize()
	initialize_default_state()

func _process(delta: float) -> void:
	cycle_timer += delta
	if cycle_timer >= CYCLE_DURATION:
		cycle_timer = fmod(cycle_timer, CYCLE_DURATION)
	
	var new_is_day: bool = cycle_timer < DAY_DURATION
	if new_is_day != is_day:
		is_day = new_is_day
		time_phase_changed.emit(is_day)

func initialize_default_state() -> void:
	dewdrops = 0
	petals = 0
	seedlings_ready = 0
	rain_clouds = 0
	full_suns = 0
	
	owned_pots = {
		"terracotta": 5,
		"ceramic_white": 0,
		"vintage_teacup": 0,
		"rattan_knit": 0,
		"pastel_cat": 0
	}
	
	nursery_grid = _create_empty_nursery_grid()
	weather_grid = _create_empty_weather_grid()
	
	window_slots.clear()
	for i in range(WINDOW_SLOT_COUNT):
		window_slots.append(_create_empty_window_slot())
	
	unlocked_plants.clear()
	unlocked_pots.clear()
	unlocked_pots.append("terracotta")
	
	milestone_shown = false
	cycle_timer = 0.0
	is_day = true

func _create_empty_nursery_grid() -> Array:
	var grid: Array = []
	for r in range(GRID_SIZE):
		var row: Array = []
		for c in range(GRID_SIZE):
			row.append(0)
		grid.append(row)
	return grid

func _create_empty_weather_grid() -> Array:
	var grid: Array = []
	for r in range(GRID_SIZE):
		var row: Array = []
		for c in range(GRID_SIZE):
			row.append({"type": "", "level": 0})
		grid.append(row)
	return grid

func _create_empty_window_slot() -> Dictionary:
	return {
		"pot_id": "",
		"plant_species": "",
		"water_given": 0,
		"sun_given": 0,
		"is_bloomed": false
	}

func unlock_plant(species_id: String) -> void:
	if species_id.is_empty():
		return
	if not unlocked_plants.has(species_id):
		unlocked_plants.append(species_id)
		catalog_updated.emit()
		check_milestone()

func unlock_pot(pot_id: String) -> void:
	if pot_id.is_empty():
		return
	if not unlocked_pots.has(pot_id):
		unlocked_pots.append(pot_id)
		catalog_updated.emit()
		check_milestone()

func sell_bloomed_plant(slot_index: int) -> bool:
	if slot_index < 0 or slot_index >= window_slots.size():
		return false
	var st: Dictionary = window_slots[slot_index]
	var species_id: String = str(st.get("plant_species", ""))
	var is_bloomed: bool = bool(st.get("is_bloomed", false))
	if species_id.is_empty() or not is_bloomed:
		return false
	
	var reward: int = GameDatabase.get_bloom_sell_reward(species_id)
	petals += reward
	unlock_plant(species_id)
	
	st["plant_species"] = ""
	st["water_given"] = 0
	st["sun_given"] = 0
	st["is_bloomed"] = false
	window_slots[slot_index] = st
	
	inventory_updated.emit()
	window_slots_updated.emit()
	catalog_updated.emit()
	SaveManager.save_game()
	return true

func check_milestone() -> void:
	if milestone_shown:
		return
	if unlocked_plants.size() >= GameDatabase.PLANT_ORDER.size() and unlocked_pots.size() >= GameDatabase.POT_ORDER.size():
		milestone_shown = true
		milestone_completed.emit()

func get_phase_progress() -> float:
	if is_day:
		return clampf(cycle_timer / DAY_DURATION, 0.0, 1.0)
	else:
		return clampf((cycle_timer - DAY_DURATION) / (CYCLE_DURATION - DAY_DURATION), 0.0, 1.0)

func emit_all_updates() -> void:
	inventory_updated.emit()
	window_slots_updated.emit()
	catalog_updated.emit()
	time_phase_changed.emit(is_day)
