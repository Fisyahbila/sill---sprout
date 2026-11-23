extends Control

## 1 Slot Pot di Ambang Jendela (Window 2).
## Menerima drop:
## - "pot": jika slot belum punya pot (atau mengganti pot jika belum ada tanaman)
## - "seedling": jika slot sudah punya pot tetapi belum ada tanaman (RNG 5 spesies)
## - "water": jika slot memiliki tanaman yang belum memenuhi kebutuhan airnya
## - "sun": jika slot memiliki tanaman yang belum memenuhi kebutuhan mataharinya

const DEWDROP_SCENE: PackedScene = preload("res://scenes/window_display/Dewdrop.tscn")
const PETAL_SCENE: PackedScene = preload("res://scenes/window_display/FallingPetal.tscn")

@export var slot_index: int = 0

@onready var slot_title_label: Label = $VBox/SlotTitleLabel
@onready var plant_area: Control = $VBox/VisualStage/PlantArea
@onready var plant_body: ColorRect = $VBox/VisualStage/PlantArea/PlantBody
@onready var plant_bloom_crown: ColorRect = $VBox/VisualStage/PlantArea/PlantBloomCrown
@onready var plant_stage_label: Label = $VBox/VisualStage/PlantArea/PlantStageLabel
@onready var dewdrop_anchor: Control = $VBox/VisualStage/DewdropAnchor
@onready var petal_anchor: Control = $VBox/VisualStage/PetalAnchor

@onready var pot_area: Control = $VBox/VisualStage/PotArea
@onready var pot_rim: ColorRect = $VBox/VisualStage/PotArea/PotRim
@onready var pot_body: ColorRect = $VBox/VisualStage/PotArea/PotBody
@onready var pot_label: Label = $VBox/VisualStage/PotArea/PotLabel
@onready var empty_pot_hint: Label = $VBox/VisualStage/EmptyPotHint

@onready var species_name_label: Label = $VBox/InfoBox/SpeciesNameLabel
@onready var requirement_label: Label = $VBox/InfoBox/RequirementLabel
@onready var remove_pot_button: Button = $VBox/InfoBox/RemovePotButton

var active_dewdrop: Node = null
var active_petal: Node = null

func _ready() -> void:
	remove_pot_button.focus_mode = Control.FOCUS_NONE
	remove_pot_button.pressed.connect(_on_remove_pot_pressed)
	refresh_from_state()

func get_slot_state() -> Dictionary:
	if slot_index >= 0 and slot_index < GameState.window_slots.size():
		return GameState.window_slots[slot_index]
	return {
		"pot_id": "",
		"plant_species": "",
		"water_given": 0,
		"sun_given": 0,
		"is_bloomed": false
	}

func has_healthy_plant() -> bool:
	var st: Dictionary = get_slot_state()
	return not str(st.get("plant_species", "")).is_empty()

func is_plant_bloomed() -> bool:
	var st: Dictionary = get_slot_state()
	return bool(st.get("is_bloomed", false)) and not str(st.get("plant_species", "")).is_empty()

func refresh_from_state() -> void:
	if not is_node_ready():
		return
	
	slot_title_label.text = "Slot #%d" % (slot_index + 1)
	var st: Dictionary = get_slot_state()
	var pot_id: String = str(st.get("pot_id", ""))
	var species_id: String = str(st.get("plant_species", ""))
	var water_given: int = int(st.get("water_given", 0))
	var sun_given: int = int(st.get("sun_given", 0))
	var is_bloomed: bool = bool(st.get("is_bloomed", false))
	
	if pot_id.is_empty():
		pot_area.visible = false
		plant_area.visible = false
		empty_pot_hint.visible = true
		empty_pot_hint.text = "Slot Kosong\n(Drag Pot ke sini)"
		species_name_label.text = "Belum Ada Pot"
		requirement_label.text = "-"
		remove_pot_button.visible = false
		return
	
	empty_pot_hint.visible = false
	pot_area.visible = true
	var pot_data: Dictionary = GameDatabase.get_pot_data(pot_id)
	var pot_color: Color = pot_data.get("color", Color(0.78, 0.45, 0.33))
	pot_body.color = pot_color
	pot_rim.color = pot_color.lightened(0.12)
	pot_label.text = str(pot_data.get("name", pot_id))
	
	if species_id.is_empty():
		plant_area.visible = false
		species_name_label.text = "Pot Siap Tanam"
		requirement_label.text = "Drag Tanaman Siap Pindah"
		remove_pot_button.visible = true
		remove_pot_button.text = "Simpan Pot"
		return
	
	plant_area.visible = true
	var plant_data: Dictionary = GameDatabase.get_plant_data(species_id)
	var plant_name: String = str(plant_data.get("name", species_id))
	var water_needed: int = int(plant_data.get("water_needed", 1))
	var sun_needed: int = int(plant_data.get("sun_needed", 1))
	var base_color: Color = plant_data.get("color", Color(0.5, 0.75, 0.5))
	
	var total_given: int = water_given + sun_given
	var stage_name: String = "Bibit"
	
	if is_bloomed:
		stage_name = "Mekar Penuh"
		plant_body.color = Color(0.36, 0.66, 0.40)
		plant_body.custom_minimum_size = Vector2(58, 72)
		plant_bloom_crown.visible = true
		plant_bloom_crown.color = base_color
	elif total_given > 0:
		stage_name = "Tumbuh / Remaja"
		plant_body.color = Color(0.42, 0.72, 0.45)
		plant_body.custom_minimum_size = Vector2(46, 54)
		plant_bloom_crown.visible = false
	else:
		stage_name = "Bibit"
		plant_body.color = Color(0.54, 0.78, 0.52)
		plant_body.custom_minimum_size = Vector2(34, 36)
		plant_bloom_crown.visible = false
	
	plant_stage_label.text = "%s\n(%s)" % [plant_name, stage_name]
	species_name_label.text = plant_name
	
	if is_bloomed:
		requirement_label.text = "Mekar! (Air %d/%d | Surya %d/%d)" % [water_given, water_needed, sun_given, sun_needed]
	else:
		requirement_label.text = "Air: %d/%d | Surya: %d/%d" % [water_given, water_needed, sun_given, sun_needed]
	
	remove_pot_button.visible = true
	remove_pot_button.text = "Ganti / Kosongkan"

func _can_drop_data(_at_position: Vector2, data: Variant) -> bool:
	if typeof(data) != TYPE_DICTIONARY:
		return false
	
	var drag_type: String = str(data.get("drag_type", ""))
	var st: Dictionary = get_slot_state()
	var current_pot: String = str(st.get("pot_id", ""))
	var current_species: String = str(st.get("plant_species", ""))
	
	if drag_type == "pot":
		var incoming_pot: String = str(data.get("pot_id", ""))
		if incoming_pot.is_empty() or int(GameState.owned_pots.get(incoming_pot, 0)) <= 0:
			return false
		# Bisa ditaruh jika slot kosong, atau mengganti pot yang belum ada tanamannya
		return current_pot.is_empty() or (current_species.is_empty() and current_pot != incoming_pot)
	
	elif drag_type == "seedling":
		if GameState.seedlings_ready <= 0:
			return false
		# Wajib ada pot dan belum ada tanaman
		return (not current_pot.is_empty()) and current_species.is_empty()
	
	elif drag_type == "water":
		if GameState.rain_clouds <= 0 or current_species.is_empty() or bool(st.get("is_bloomed", false)):
			return false
		var p_data: Dictionary = GameDatabase.get_plant_data(current_species)
		return int(st.get("water_given", 0)) < int(p_data.get("water_needed", 0))
	
	elif drag_type == "sun":
		if GameState.full_suns <= 0 or current_species.is_empty() or bool(st.get("is_bloomed", false)):
			return false
		var p_data: Dictionary = GameDatabase.get_plant_data(current_species)
		return int(st.get("sun_given", 0)) < int(p_data.get("sun_needed", 0))
	
	return false

func _drop_data(_at_position: Vector2, data: Variant) -> void:
	if not _can_drop_data(_at_position, data):
		return
	
	var drag_type: String = str(data.get("drag_type", ""))
	var st: Dictionary = get_slot_state()
	
	if drag_type == "pot":
		var incoming_pot: String = str(data.get("pot_id", ""))
		var old_pot: String = str(st.get("pot_id", ""))
		if not old_pot.is_empty():
			GameState.owned_pots[old_pot] = int(GameState.owned_pots.get(old_pot, 0)) + 1
		GameState.owned_pots[incoming_pot] = int(GameState.owned_pots.get(incoming_pot, 0)) - 1
		st["pot_id"] = incoming_pot
		GameState.unlock_pot(incoming_pot)
		AudioManager.play_sfx("slide")
	
	elif drag_type == "seedling":
		GameState.seedlings_ready -= 1
		var random_species: String = GameDatabase.get_random_plant_species()
		st["plant_species"] = random_species
		st["water_given"] = 0
		st["sun_given"] = 0
		st["is_bloomed"] = false
		AudioManager.play_sfx("slide")
	
	elif drag_type == "water":
		GameState.rain_clouds -= 1
		st["water_given"] = int(st.get("water_given", 0)) + 1
		AudioManager.play_sfx("dewdrop")
		_check_and_handle_bloom(st)
	
	elif drag_type == "sun":
		GameState.full_suns -= 1
		st["sun_given"] = int(st.get("sun_given", 0)) + 1
		AudioManager.play_sfx("chime")
		_check_and_handle_bloom(st)
	
	GameState.window_slots[slot_index] = st
	_play_slot_pulse()
	GameState.inventory_updated.emit()
	GameState.window_slots_updated.emit()
	SaveManager.save_game()

func _check_and_handle_bloom(st: Dictionary) -> void:
	var species_id: String = str(st.get("plant_species", ""))
	if species_id.is_empty():
		return
	var p_data: Dictionary = GameDatabase.get_plant_data(species_id)
	var w_need: int = int(p_data.get("water_needed", 1))
	var s_need: int = int(p_data.get("sun_needed", 1))
	
	if int(st.get("water_given", 0)) >= w_need and int(st.get("sun_given", 0)) >= s_need:
		st["is_bloomed"] = true
		AudioManager.play_sfx("chime")
		GameState.unlock_plant(species_id)

func _on_remove_pot_pressed() -> void:
	var st: Dictionary = get_slot_state()
	var current_pot: String = str(st.get("pot_id", ""))
	if current_pot.is_empty():
		return
	
	# Kembalikan pot ke inventori pemain dan kosongkan slot agar pemain bisa menanam ulang/koleksi spesies lain
	GameState.owned_pots[current_pot] = int(GameState.owned_pots.get(current_pot, 0)) + 1
	st["pot_id"] = ""
	st["plant_species"] = ""
	st["water_given"] = 0
	st["sun_given"] = 0
	st["is_bloomed"] = false
	GameState.window_slots[slot_index] = st
	
	if is_instance_valid(active_dewdrop):
		active_dewdrop.queue_free()
		active_dewdrop = null
	if is_instance_valid(active_petal):
		active_petal.queue_free()
		active_petal = null
	
	AudioManager.play_sfx("slide")
	GameState.inventory_updated.emit()
	GameState.window_slots_updated.emit()
	SaveManager.save_game()

func spawn_leaf_dewdrop() -> void:
	if not has_healthy_plant():
		return
	if is_instance_valid(active_dewdrop):
		return
	var drop: Control = DEWDROP_SCENE.instantiate() as Control
	dewdrop_anchor.add_child(drop)
	drop.position = Vector2(randf_range(-16.0, 16.0), randf_range(-10.0, 8.0))
	active_dewdrop = drop

func expire_leaf_dewdrop() -> void:
	if is_instance_valid(active_dewdrop):
		if active_dewdrop.has_method("expire_dewdrop"):
			active_dewdrop.call("expire_dewdrop")
		else:
			active_dewdrop.queue_free()
		active_dewdrop = null

func spawn_falling_petal() -> bool:
	if not is_plant_bloomed():
		return false
	if is_instance_valid(active_petal):
		return false
	var petal: Control = PETAL_SCENE.instantiate() as Control
	petal_anchor.add_child(petal)
	petal.position = Vector2(randf_range(-28.0, 28.0), randf_range(-6.0, 10.0))
	active_petal = petal
	return true

func _play_slot_pulse() -> void:
	pivot_offset = size * 0.5
	var tw: Tween = create_tween()
	tw.tween_property(self, "scale", Vector2(1.04, 1.04), 0.08).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(self, "scale", Vector2.ONE, 0.08).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
