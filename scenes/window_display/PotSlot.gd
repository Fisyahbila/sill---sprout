extends Control

## 1 Slot Pot transparan di atas ambang jendela (Window 2).
## Menampilkan sprite pot (res://assets/art/pots/) dan tahapan tumbuh tanaman (res://assets/art/plants/).
## Menerima drop / klik cepat:
## - "pot": jika slot belum punya pot (atau mengganti pot yang belum ada tanamannya)
## - "seedling": jika slot sudah punya pot tetapi belum ada tanaman (RNG 5 spesies)
## - "water": jika tanaman belum memenuhi kebutuhan airnya
## - "sun": jika tanaman belum memenuhi kebutuhan mataharinya
## Klik slot untuk memilihnya sebagai target klik cepat Awan Hujan / Matahari Penuh.

signal slot_selected(index: int)

const COZY := preload("res://scripts/CozyTheme.gd")
const DEWDROP_SCENE: PackedScene = preload("res://scenes/window_display/Dewdrop.tscn")
const PETAL_SCENE: PackedScene = preload("res://scenes/window_display/FallingPetal.tscn")
const PLANT_AREA_SIZE: Vector2 = Vector2(94, 94)
const PLANT_TEX_BOTTOM_RATIO: float = 496.0 / 512.0

const POT_LAYOUT: Dictionary = {
	"terracotta": {"pos": Vector2(13.0, 140.0), "size": Vector2(88.0, 76.0), "cx": 57.0, "rim_y": 158.5},
	"ceramic_white": {"pos": Vector2(13.0, 140.0), "size": Vector2(88.0, 76.0), "cx": 57.0, "rim_y": 158.2},
	"vintage_teacup": {"pos": Vector2(7.0, 132.0), "size": Vector2(102.0, 84.0), "cx": 50.0, "rim_y": 172.5},
	"rattan_knit": {"pos": Vector2(13.0, 140.0), "size": Vector2(88.0, 76.0), "cx": 57.0, "rim_y": 160.5},
	"pastel_cat": {"pos": Vector2(13.0, 140.0), "size": Vector2(88.0, 76.0), "cx": 57.0, "rim_y": 160.5},
}

const SPECIES_SEATING_DEPTH: Dictionary = {
	"violet_seedling": 0.5,
	"violet_growing": 5.5,
	"violet_bloomed": 5.5,
	"cactus_seedling": 1.0,
	"cactus_growing": 1.5,
	"cactus_bloomed": 1.5,
	"orchid_seedling": 0.0,
	"orchid_growing": 0.0,
	"orchid_bloomed": 0.0,
	"lavender_seedling": 0.5,
	"lavender_growing": 1.5,
	"lavender_bloomed": 2.0,
	"jasmine_seedling": 0.5,
	"jasmine_growing": 0.5,
	"jasmine_bloomed": 2.5,
}

@export var slot_index: int = 0

@onready var select_frame: ReferenceRect = $SelectFrame
@onready var drop_hint: ReferenceRect = $DropHint
@onready var empty_pot_hint: Label = $EmptyPotHint
@onready var info_tag: Panel = $InfoTag
@onready var species_name_label: Label = $InfoTag/SpeciesNameLabel
@onready var requirement_label: Label = $InfoTag/RequirementLabel
@onready var plant_area: Control = $PlantArea
@onready var plant_sprite: TextureRect = $PlantArea/PlantSprite
@onready var plant_body: ColorRect = $PlantArea/PlantBody
@onready var plant_bloom_crown: ColorRect = $PlantArea/PlantBloomCrown
@onready var pot_area: Control = $PotArea
@onready var pot_sprite: TextureRect = $PotArea/PotSprite
@onready var pot_rim: ColorRect = $PotArea/PotRim
@onready var pot_body: ColorRect = $PotArea/PotBody
@onready var pot_outline: ReferenceRect = $PotArea/PotOutline
@onready var dewdrop_anchor: Control = $DewdropAnchor
@onready var petal_anchor: Control = $PetalAnchor
@onready var remove_pot_button: Button = $RemovePotButton
@onready var sell_button: Button = $SellButton
@onready var sell_icon_rect: TextureRect = $SellButton/IconRect

var active_dewdrop: Node = null
var active_petal: Node = null
var is_selected: bool = false
var _last_stage_key: String = ""

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	info_tag.add_theme_stylebox_override("panel", COZY.make_box(Color(COZY.PANEL_BG, 0.95), COZY.BORDER, 1, 10, 4.0))
	var x_normal: StyleBoxFlat = COZY.make_box(Color("#EBDAC0"), COZY.BORDER, 1, 6, 0.0)
	var x_hover: StyleBoxFlat = COZY.make_box(Color("#F6EADA"), COZY.BORDER, 1, 6, 0.0)
	remove_pot_button.add_theme_stylebox_override("normal", x_normal)
	remove_pot_button.add_theme_stylebox_override("hover", x_hover)
	remove_pot_button.add_theme_stylebox_override("pressed", x_normal)
	remove_pot_button.focus_mode = Control.FOCUS_NONE
	remove_pot_button.pressed.connect(_on_remove_pot_pressed)
	
	var sell_normal: StyleBoxFlat = COZY.make_box(Color("#F6DCE2"), Color("#8C5866"), 1, 8, 3.0)
	sell_normal.content_margin_left = 22.0
	sell_normal.content_margin_right = 6.0
	var sell_hover: StyleBoxFlat = COZY.make_box(Color("#FCEBF0"), Color("#6E3F4C"), 1, 8, 3.0)
	sell_hover.content_margin_left = 22.0
	sell_hover.content_margin_right = 6.0
	var sell_pressed: StyleBoxFlat = COZY.make_box(Color("#E8C4CD"), Color("#6E3F4C"), 1, 8, 3.0)
	sell_pressed.content_margin_left = 22.0
	sell_pressed.content_margin_right = 6.0
	sell_button.add_theme_stylebox_override("normal", sell_normal)
	sell_button.add_theme_stylebox_override("hover", sell_hover)
	sell_button.add_theme_stylebox_override("pressed", sell_pressed)
	sell_button.add_theme_stylebox_override("hover_pressed", sell_pressed)
	for col_name: String in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
		sell_button.add_theme_color_override(col_name, Color("#4A2630"))
	sell_button.focus_mode = Control.FOCUS_NONE
	sell_button.pressed.connect(_on_sell_button_pressed)
	var petal_tex: Texture2D = GameDatabase.get_ui_texture("petal")
	if petal_tex != null:
		sell_icon_rect.texture = petal_tex
		sell_icon_rect.visible = true
	
	set_selected(false)
	refresh_from_state()

func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		var mb: InputEventMouseButton = event as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_LEFT and mb.pressed:
			slot_selected.emit(slot_index)
			accept_event()

func set_selected(value: bool) -> void:
	is_selected = value
	if is_node_ready():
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

func get_plant_display_name() -> String:
	var species_id: String = str(get_slot_state().get("plant_species", ""))
	return str(GameDatabase.get_plant_data(species_id).get("name", "Plant"))

func refresh_from_state() -> void:
	if not is_node_ready():
		return
	
	var st: Dictionary = get_slot_state()
	var pot_id: String = str(st.get("pot_id", ""))
	var species_id: String = str(st.get("plant_species", ""))
	var water_given: int = int(st.get("water_given", 0))
	var sun_given: int = int(st.get("sun_given", 0))
	var is_bloomed: bool = bool(st.get("is_bloomed", false))
	
	var has_plant: bool = not species_id.is_empty()
	var show_selected_ui: bool = is_selected and has_plant
	select_frame.visible = show_selected_ui
	
	if pot_id.is_empty():
		pot_area.visible = false
		plant_area.visible = false
		info_tag.visible = false
		remove_pot_button.visible = false
		sell_button.visible = false
		drop_hint.visible = true
		empty_pot_hint.visible = true
		_last_stage_key = ""
		tooltip_text = "Slot #%d empty — drag a pot from the rack here" % (slot_index + 1)
		return
	
	drop_hint.visible = false
	empty_pot_hint.visible = false
	pot_area.visible = true
	
	var pot_data: Dictionary = GameDatabase.get_pot_data(pot_id)
	var pot_color: Color = pot_data.get("color", Color(0.78, 0.45, 0.33))
	var pot_name: String = str(pot_data.get("name", pot_id))
	var pot_tex: Texture2D = GameDatabase.get_pot_texture(pot_id)
	
	var pot_cfg: Dictionary = POT_LAYOUT.get(pot_id, POT_LAYOUT["terracotta"])
	pot_area.position = pot_cfg["pos"]
	pot_area.size = pot_cfg["size"]
	
	if pot_tex != null:
		pot_sprite.texture = pot_tex
		pot_sprite.visible = true
		pot_rim.visible = false
		pot_body.visible = false
		pot_outline.visible = false
	else:
		pot_sprite.visible = false
		pot_rim.visible = true
		pot_body.visible = true
		pot_outline.visible = true
		pot_body.color = pot_color
		pot_rim.color = pot_color.lightened(0.12)
	
	if species_id.is_empty():
		plant_area.visible = false
		info_tag.visible = false
		sell_button.visible = false
		remove_pot_button.visible = true
		remove_pot_button.position = Vector2(90.0, 122.0)
		_last_stage_key = ""
		tooltip_text = "%s — drag a Ready Seedling to this pot" % pot_name
		return
	
	info_tag.visible = show_selected_ui
	remove_pot_button.visible = show_selected_ui
	sell_button.visible = show_selected_ui and is_bloomed
	if show_selected_ui and is_bloomed:
		info_tag.position = Vector2(0.0, -8.0)
		remove_pot_button.position = Vector2(93.0, -5.0)
		sell_button.position = Vector2(7.0, 33.0)
	else:
		info_tag.position = Vector2(0.0, 2.0)
		remove_pot_button.position = Vector2(93.0, 5.0)
	
	plant_area.visible = true
	plant_area.rotation = 0.0
	plant_area.size = PLANT_AREA_SIZE
	plant_area.pivot_offset = Vector2(PLANT_AREA_SIZE.x * 0.5, PLANT_AREA_SIZE.y)
	
	var plant_data: Dictionary = GameDatabase.get_plant_data(species_id)
	var plant_name: String = str(plant_data.get("name", species_id))
	var water_needed: int = int(plant_data.get("water_needed", 1))
	var sun_needed: int = int(plant_data.get("sun_needed", 1))
	var base_color: Color = plant_data.get("color", Color(0.5, 0.75, 0.5))
	
	var stage_name: String = "Seedling"
	var stage_key: String = "seedling"
	var body_size: Vector2 = Vector2(30, 34)
	var body_color: Color = Color(0.54, 0.78, 0.52)
	if is_bloomed:
		stage_name = "Full Bloom"
		stage_key = "bloomed"
		body_size = Vector2(46, 64)
		body_color = Color(0.36, 0.66, 0.40)
	elif water_given + sun_given > 0:
		stage_name = "Growing"
		stage_key = "growing"
		body_size = Vector2(38, 50)
		body_color = Color(0.42, 0.72, 0.45)
	
	var seating_depth: float = float(SPECIES_SEATING_DEPTH.get("%s_%s" % [species_id, stage_key], 1.5))
	var target_bottom_y: float = float(pot_cfg["rim_y"]) + seating_depth
	var plant_top_y: float = roundf(target_bottom_y - (PLANT_TEX_BOTTOM_RATIO * PLANT_AREA_SIZE.y))
	var plant_left_x: float = roundf(float(pot_cfg["cx"]) - (PLANT_AREA_SIZE.x * 0.5))
	plant_area.position = Vector2(plant_left_x, plant_top_y)
	
	var plant_tex: Texture2D = GameDatabase.get_plant_stage_texture(species_id, stage_key)
	if plant_tex != null:
		plant_sprite.texture = plant_tex
		plant_sprite.visible = true
		plant_body.visible = false
		plant_bloom_crown.visible = false
	else:
		plant_sprite.visible = false
		plant_body.visible = true
		plant_body.color = body_color
		plant_body.size = body_size
		plant_body.position = Vector2((PLANT_AREA_SIZE.x - body_size.x) * 0.5, PLANT_AREA_SIZE.y - body_size.y)
		plant_bloom_crown.visible = is_bloomed
		plant_bloom_crown.color = base_color
		plant_bloom_crown.size = Vector2(70, 28)
		plant_bloom_crown.position = Vector2((PLANT_AREA_SIZE.x - 70.0) * 0.5, plant_body.position.y - 16.0)
	
	if _last_stage_key != "" and _last_stage_key != stage_key:
		_play_growth_transition_anim(stage_key == "bloomed")
	_last_stage_key = stage_key
	
	species_name_label.text = plant_name
	if is_bloomed:
		var flower_cnt: int = GameDatabase.get_bloom_flower_count(species_id)
		var sell_reward: int = GameDatabase.get_bloom_sell_reward(species_id)
		var flower_word: String = "Flower" if flower_cnt == 1 else "Flowers"
		requirement_label.text = "Full Bloom · %d %s" % [flower_cnt, flower_word]
		sell_button.text = "Sell (+%d)" % sell_reward
		sell_button.tooltip_text = "Sell %s (%d %s) for +%d Petals" % [plant_name, flower_cnt, flower_word, sell_reward]
	else:
		requirement_label.text = "Water %d/%d · Sun %d/%d" % [water_given, water_needed, sun_given, sun_needed]
	tooltip_text = "%s (%s) in %s\nClick to select" % [plant_name, stage_name, pot_name]

func can_accept_care(care_type: String) -> bool:
	return _can_drop_data(Vector2.ZERO, {"drag_type": care_type})

func apply_care(care_type: String) -> bool:
	var data: Dictionary = {"drag_type": care_type}
	if not _can_drop_data(Vector2.ZERO, data):
		return false
	_drop_data(Vector2.ZERO, data)
	return true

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
		return current_pot.is_empty() or (current_species.is_empty() and current_pot != incoming_pot)
	
	elif drag_type == "seedling":
		if GameState.seedlings_ready <= 0:
			return false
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
		AudioManager.play_sfx("petal_chime")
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
		AudioManager.play_sfx("bloom")
		GameState.unlock_plant(species_id)

func _on_remove_pot_pressed() -> void:
	var st: Dictionary = get_slot_state()
	var current_pot: String = str(st.get("pot_id", ""))
	if current_pot.is_empty():
		return
	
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
	
	AudioManager.play_sfx("ui_click")
	GameState.inventory_updated.emit()
	GameState.window_slots_updated.emit()
	SaveManager.save_game()

func _on_sell_button_pressed() -> void:
	var st: Dictionary = get_slot_state()
	var species_id: String = str(st.get("plant_species", ""))
	if species_id.is_empty() or not bool(st.get("is_bloomed", false)):
		return
	
	var reward: int = GameDatabase.get_bloom_sell_reward(species_id)
	if not GameState.sell_bloomed_plant(slot_index):
		return
	
	if is_instance_valid(active_dewdrop):
		active_dewdrop.queue_free()
		active_dewdrop = null
	if is_instance_valid(active_petal):
		active_petal.queue_free()
		active_petal = null
	
	is_selected = false
	_last_stage_key = ""
	AudioManager.play_sfx("petal_chime")
	_spawn_floating_sell_text(reward)
	_play_slot_pulse()
	refresh_from_state()

func _spawn_floating_sell_text(reward: int) -> void:
	var float_lbl: Label = Label.new()
	float_lbl.z_index = 10
	float_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	float_lbl.text = "+%d Petals" % reward
	float_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	float_lbl.size = Vector2(114.0, 24.0)
	float_lbl.position = Vector2(0.0, 52.0)
	float_lbl.add_theme_font_size_override("font_size", 14)
	float_lbl.add_theme_color_override("font_color", Color("#9E3B52"))
	float_lbl.add_theme_color_override("font_outline_color", Color("#FAF3E6"))
	float_lbl.add_theme_constant_override("outline_size", 4)
	add_child(float_lbl)
	
	var tw: Tween = create_tween().set_parallel(true)
	tw.tween_property(float_lbl, "position:y", 16.0, 0.85).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tw.tween_property(float_lbl, "modulate:a", 0.0, 0.85).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.chain().tween_callback(float_lbl.queue_free)

func spawn_leaf_dewdrop() -> void:
	if not has_healthy_plant():
		return
	if is_instance_valid(active_dewdrop):
		return
	var drop: Control = DEWDROP_SCENE.instantiate() as Control
	dewdrop_anchor.add_child(drop)
	drop.position = Vector2(randf_range(-14.0, 14.0), randf_range(-6.0, 6.0))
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
	petal.position = Vector2(randf_range(-26.0, 26.0), randf_range(-4.0, 6.0))
	active_petal = petal
	return true

func _play_slot_pulse() -> void:
	pivot_offset = size * 0.5
	var tw: Tween = create_tween()
	tw.tween_property(self, "scale", Vector2(1.05, 1.05), 0.08).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(self, "scale", Vector2.ONE, 0.09).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)

func _play_growth_transition_anim(is_bloom: bool) -> void:
	plant_area.pivot_offset = Vector2(plant_area.size.x * 0.5, plant_area.size.y)
	plant_area.scale = Vector2(0.75, 0.75)
	var peak_scale: Vector2 = Vector2(1.16, 1.16) if is_bloom else Vector2(1.08, 1.08)
	var tw: Tween = create_tween()
	tw.tween_property(plant_area, "scale", peak_scale, 0.16).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(plant_area, "scale", Vector2.ONE, 0.14).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
