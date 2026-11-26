extends Control

## Window 2: Ambang Jendela dengan integrasi aset Fase 5:
## - Latar langit sky_day.png & sky_night.png (crossfade halus saat pergantian siklus Pagi/Malam).
## - Bingkai jendela window_frame.png (1280x720 full-bleed dengan 3 kaca transparan).
## - 5 PotSlot transparan berjajar di atas ambang jendela.
## - Elemen perawatan melayang (Awan Hujan kiri, Matahari Penuh kanan) dengan kartu ui_card_weather.png + sprite tile_water_32 / tile_sun_32.
## - Rak inventori Pot & Bibit di bawah ambang jendela (ui_panel_shelf_bottom.png + icon_inventory.png).
## - Dewdrop (50%/tanaman + Anti Soft-Lock di kaca panel 1, hangus di 50% bar Pagi) & Falling Petal (15-55 detik).

const COZY := preload("res://scripts/CozyTheme.gd")
const DRAG_TOKEN_SCRIPT: GDScript = preload("res://scripts/DragItemToken.gd")
const DEWDROP_SCENE: PackedScene = preload("res://scenes/window_display/Dewdrop.tscn")

const DAY_SKY_COLOR: Color = Color(0.80, 0.90, 0.95, 1.0)
const NIGHT_SKY_COLOR: Color = Color(0.20, 0.24, 0.40, 1.0)
const DAY_FRAME_MODULATE: Color = Color(1.0, 1.0, 1.0, 1.0)
const NIGHT_FRAME_MODULATE: Color = Color(0.76, 0.80, 0.92, 1.0)

const PETAL_CHECK_INTERVAL_MIN: float = 15.0
const PETAL_CHECK_INTERVAL_MAX: float = 55.0
const PLANT_DEWDROP_SPAWN_CHANCE: float = 0.50
const DEWDROP_EXPIRE_PROGRESS: float = 0.50

const RACK_TOKEN_SIZE: Vector2 = Vector2(124, 68)
const CARE_TOKEN_SIZE: Vector2 = Vector2(136, 156)

@onready var sky_fallback_rect: ColorRect = $SkyFallbackRect
@onready var sky_day_tex: TextureRect = $SkyDayTex
@onready var sky_night_tex: TextureRect = $SkyNightTex
@onready var window_frame_tex: TextureRect = $WindowFrameTex
@onready var fallback_window_frame: Control = $FallbackWindowFrame
@onready var glass_dewdrop_anchor: Control = $GlassDewdropAnchor

@onready var slots_container: HBoxContainer = $SillSlots
@onready var care_left: Control = $CareLeft
@onready var care_right: Control = $CareRight
@onready var water_anchor: Control = $CareLeft/WaterAnchor
@onready var sun_anchor: Control = $CareRight/SunAnchor

@onready var inventory_shelf: PanelContainer = $InventoryShelf
@onready var shelf_bg_tex: TextureRect = $InventoryShelf/ShelfBgTex
@onready var shelf_icon_tex: TextureRect = $InventoryShelf/Margin/VBox/HeaderRow/ShelfIconTex
@onready var pots_token_box: HBoxContainer = $InventoryShelf/Margin/VBox/TokensRow/PotsCompartment/PotsTokenBox
@onready var seedling_token_box: HBoxContainer = $InventoryShelf/Margin/VBox/TokensRow/SeedlingCompartment/SeedlingTokenBox
@onready var feedback_label: Label = $InventoryShelf/Margin/VBox/HeaderRow/FeedbackLabel

var pot_slots: Array[Node] = []
var pot_tokens: Dictionary = {}
var seedling_token: Panel = null
var water_token: Panel = null
var sun_token: Panel = null

var selected_slot_index: int = -1
var glass_dewdrop_node: Node = null
var _sky_tween: Tween = null
var _petal_timer: float = 20.0
var _dewdrops_expired_this_morning: bool = false

func _ready() -> void:
	_setup_environment_textures()
	inventory_shelf.visible = false
	
	pot_slots.clear()
	for child: Node in slots_container.get_children():
		pot_slots.append(child)
		if child.has_signal("slot_selected"):
			child.connect("slot_selected", _on_slot_selected)
	
	_build_drag_tokens()
	
	if not GameState.inventory_updated.is_connected(_on_inventory_updated):
		GameState.inventory_updated.connect(_on_inventory_updated)
	if not GameState.window_slots_updated.is_connected(_on_window_slots_updated):
		GameState.window_slots_updated.connect(_on_window_slots_updated)
	if not GameState.time_phase_changed.is_connected(_on_time_phase_changed):
		GameState.time_phase_changed.connect(_on_time_phase_changed)
	
	_apply_environment_phase(GameState.is_day, false)
	_on_inventory_updated()
	_on_window_slots_updated()
	_set_selected_slot(-1)
	
	if GameState.is_day and GameState.get_phase_progress() < DEWDROP_EXPIRE_PROGRESS:
		_spawn_morning_dewdrops()
	else:
		_dewdrops_expired_this_morning = true
	
	_reset_petal_timer()

func _setup_environment_textures() -> void:
	var day_tex: Texture2D = GameDatabase.get_environment_texture("sky_day")
	var night_tex: Texture2D = GameDatabase.get_environment_texture("sky_night")
	var frame_tex: Texture2D = GameDatabase.get_environment_texture("window_frame")
	var shelf_tex: Texture2D = GameDatabase.get_ui_texture("panel_shelf_bottom")
	var inv_icon: Texture2D = GameDatabase.get_ui_texture("inventory")
	
	if day_tex != null:
		sky_day_tex.texture = day_tex
		sky_day_tex.visible = true
	if night_tex != null:
		sky_night_tex.texture = night_tex
		sky_night_tex.visible = true
	
	if frame_tex != null:
		window_frame_tex.texture = frame_tex
		window_frame_tex.visible = true
		fallback_window_frame.visible = false
	else:
		window_frame_tex.visible = false
		fallback_window_frame.visible = true
	
	if shelf_tex != null:
		shelf_bg_tex.texture = shelf_tex
		shelf_bg_tex.visible = true
		inventory_shelf.add_theme_stylebox_override("panel", StyleBoxEmpty.new())
	if inv_icon != null:
		shelf_icon_tex.texture = inv_icon
		shelf_icon_tex.visible = true

func toggle_inventory_shelf() -> void:
	inventory_shelf.visible = not inventory_shelf.visible

func set_inventory_shelf_visible(v: bool) -> void:
	inventory_shelf.visible = v

func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		var mb: InputEventMouseButton = event as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_LEFT and mb.pressed and selected_slot_index != -1:
			_set_selected_slot(-1)

func _input(event: InputEvent) -> void:
	if not is_visible_in_tree():
		return
	if event is InputEventKey:
		var key_event: InputEventKey = event as InputEventKey
		if key_event.keycode in [KEY_UP, KEY_DOWN, KEY_LEFT, KEY_RIGHT]:
			get_viewport().set_input_as_handled()

func _process(delta: float) -> void:
	if not _dewdrops_expired_this_morning:
		if (not GameState.is_day) or (GameState.get_phase_progress() >= DEWDROP_EXPIRE_PROGRESS):
			_expire_all_active_dewdrops()
			_dewdrops_expired_this_morning = true
	
	_petal_timer -= delta
	if _petal_timer <= 0.0:
		_reset_petal_timer()
		_try_spawn_random_falling_petal()

func _reset_petal_timer() -> void:
	_petal_timer = randf_range(PETAL_CHECK_INTERVAL_MIN, PETAL_CHECK_INTERVAL_MAX)

func _create_token(parent: Control, token_size: Vector2, floating: bool) -> Panel:
	var token: Panel = Panel.new()
	token.set_script(DRAG_TOKEN_SCRIPT)
	token.set("token_size", token_size)
	token.set("floating_style", floating)
	token.set("quick_use_enabled", floating)
	parent.add_child(token)
	return token

func _build_drag_tokens() -> void:
	for child: Node in pots_token_box.get_children():
		child.queue_free()
	for child: Node in seedling_token_box.get_children():
		child.queue_free()
	
	# Rak bawah ambang: 5 jenis pot + Tanaman Siap Pindah
	pot_tokens.clear()
	for pot_id: String in GameDatabase.POT_ORDER:
		var p_data: Dictionary = GameDatabase.get_pot_data(pot_id)
		var pot_tex: Texture2D = GameDatabase.get_pot_texture(pot_id)
		var token: Panel = _create_token(pots_token_box, RACK_TOKEN_SIZE, false)
		token.call("configure_token", "pot", str(p_data.get("name", pot_id)), p_data.get("color", Color(0.78, 0.45, 0.33)), pot_id, "", pot_tex)
		token.tooltip_text = "%s — drag to an empty slot on the windowsill" % str(p_data.get("name", pot_id))
		pot_tokens[pot_id] = token
	
	var seedling_tex: Texture2D = GameDatabase.get_tile_texture("nursery", 64)
	seedling_token = _create_token(seedling_token_box, RACK_TOKEN_SIZE, false)
	seedling_token.call("configure_token", "seedling", "Ready Seedling", Color(0.45, 0.74, 0.48), "", "", seedling_tex)
	seedling_token.tooltip_text = "Ready Seedling — drag to an empty pot (random species)"
	
	# Elemen perawatan melayang di sisi kiri & kanan jendela
	var water_tex: Texture2D = GameDatabase.get_tile_texture("water", 32)
	water_token = _create_token(water_anchor, CARE_TOKEN_SIZE, true)
	water_token.call("configure_token", "water", "Rain Cloud", Color(0.56, 0.76, 0.92), "", "+1 Water", water_tex)
	water_token.tooltip_text = "Drag to a plant, or click to give +1 Water to the selected plant"
	water_token.connect("quick_used", _on_care_quick_used)
	
	var sun_tex: Texture2D = GameDatabase.get_tile_texture("sun", 32)
	sun_token = _create_token(sun_anchor, CARE_TOKEN_SIZE, true)
	sun_token.call("configure_token", "sun", "Full Sun", Color(0.97, 0.80, 0.42), "", "+1 Sun", sun_tex)
	sun_token.tooltip_text = "Drag to a plant, or click to give +1 Sun to the selected plant"
	sun_token.connect("quick_used", _on_care_quick_used)

func _on_inventory_updated() -> void:
	var visible_pot_ids: Array[String] = []
	for pot_id: String in GameDatabase.POT_ORDER:
		var count: int = int(GameState.owned_pots.get(pot_id, 0))
		if (count > 0) or GameState.unlocked_pots.has(pot_id):
			visible_pot_ids.append(pot_id)
	
	# Sesuaikan lebar kartu pot secara dinamis di dalam kompartemen kiri (lebar area ~270px)
	var pot_card_w: float = 116.0
	if visible_pot_ids.size() == 3:
		pot_card_w = 84.0
	elif visible_pot_ids.size() == 4:
		pot_card_w = 63.0
	elif visible_pot_ids.size() >= 5:
		pot_card_w = 50.0
	
	for pot_id: String in pot_tokens.keys():
		var token: Panel = pot_tokens[pot_id]
		var count: int = int(GameState.owned_pots.get(pot_id, 0))
		token.call("set_card_width", pot_card_w)
		token.call("set_count", count)
		token.visible = visible_pot_ids.has(pot_id)
	
	if seedling_token != null:
		seedling_token.call("set_count", GameState.seedlings_ready)
	if water_token != null:
		water_token.call("set_count", GameState.rain_clouds)
	if sun_token != null:
		sun_token.call("set_count", GameState.full_suns)

func _on_window_slots_updated() -> void:
	for slot_node: Node in pot_slots:
		if slot_node.has_method("refresh_from_state"):
			slot_node.call("refresh_from_state")
	if selected_slot_index >= 0 and selected_slot_index < pot_slots.size():
		if not bool(pot_slots[selected_slot_index].call("has_healthy_plant")):
			_set_selected_slot(-1)
	_update_care_cards_visibility()

func _on_slot_selected(index: int) -> void:
	if index < 0 or index >= pot_slots.size():
		return
	if not bool(pot_slots[index].call("has_healthy_plant")):
		return
	AudioManager.play_sfx("ui_click")
	_set_selected_slot(-1 if index == selected_slot_index else index)

func _set_selected_slot(index: int) -> void:
	selected_slot_index = index
	for i in range(pot_slots.size()):
		pot_slots[i].call("set_selected", i == selected_slot_index)
	_update_care_cards_visibility()

func _update_care_cards_visibility() -> void:
	var has_selected_plant: bool = false
	if selected_slot_index >= 0 and selected_slot_index < pot_slots.size():
		has_selected_plant = bool(pot_slots[selected_slot_index].call("has_healthy_plant"))
	if care_left != null:
		care_left.visible = has_selected_plant
	if care_right != null:
		care_right.visible = has_selected_plant

func _on_care_quick_used(care_type: String) -> void:
	var care_name: String = "Water" if care_type == "water" else "Sun"
	var target: Node = null
	
	if selected_slot_index >= 0 and selected_slot_index < pot_slots.size():
		var selected_slot: Node = pot_slots[selected_slot_index]
		if bool(selected_slot.call("can_accept_care", care_type)):
			target = selected_slot
	if target == null:
		for slot_node: Node in pot_slots:
			if bool(slot_node.call("can_accept_care", care_type)):
				target = slot_node
				break
	
	if target == null:
		feedback_label.text = "No plant currently needs %s." % care_name
		return
	
	var plant_name: String = str(target.call("get_plant_display_name"))
	var target_index: int = int(target.get("slot_index"))
	if bool(target.call("apply_care", care_type)):
		_set_selected_slot(target_index)
		feedback_label.text = "+1 %s for %s (Slot #%d)" % [care_name, plant_name, target_index + 1]

func _on_time_phase_changed(is_day: bool) -> void:
	_apply_environment_phase(is_day, true)
	if is_day:
		_spawn_morning_dewdrops()

func _apply_environment_phase(is_day: bool, animate: bool) -> void:
	var target_sky: Color = DAY_SKY_COLOR if is_day else NIGHT_SKY_COLOR
	var target_day_alpha: float = 1.0 if is_day else 0.0
	var target_night_alpha: float = 0.0 if is_day else 1.0
	var target_frame_mod: Color = DAY_FRAME_MODULATE if is_day else NIGHT_FRAME_MODULATE
	
	if _sky_tween != null and _sky_tween.is_valid():
		_sky_tween.kill()
	
	if not animate:
		sky_fallback_rect.color = target_sky
		sky_day_tex.modulate.a = target_day_alpha
		sky_night_tex.modulate.a = target_night_alpha
		window_frame_tex.modulate = target_frame_mod
	else:
		_sky_tween = create_tween().set_parallel(true).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
		_sky_tween.tween_property(sky_fallback_rect, "color", target_sky, 2.2)
		_sky_tween.tween_property(sky_day_tex, "modulate:a", target_day_alpha, 2.2)
		_sky_tween.tween_property(sky_night_tex, "modulate:a", target_night_alpha, 2.2)
		_sky_tween.tween_property(window_frame_tex, "modulate", target_frame_mod, 2.2)

func _spawn_morning_dewdrops() -> void:
	_dewdrops_expired_this_morning = false
	
	# 1. Wajib spawn 1 Embun Pagi di pojok kiri bawah kaca panel pertama (Anti Soft-Lock)
	if not is_instance_valid(glass_dewdrop_node):
		var glass_drop: Control = DEWDROP_SCENE.instantiate() as Control
		glass_dewdrop_anchor.add_child(glass_drop)
		glass_drop.position = Vector2.ZERO
		glass_dewdrop_node = glass_drop
	
	# 2. Spawn Embun Pagi secara acak (50%) pada tanaman sehat yang sudah tertanam
	for slot_node: Node in pot_slots:
		if slot_node.has_method("has_healthy_plant") and bool(slot_node.call("has_healthy_plant")):
			if randf() <= PLANT_DEWDROP_SPAWN_CHANCE:
				slot_node.call("spawn_leaf_dewdrop")

func _expire_all_active_dewdrops() -> void:
	if is_instance_valid(glass_dewdrop_node):
		if glass_dewdrop_node.has_method("expire_dewdrop"):
			glass_dewdrop_node.call("expire_dewdrop")
		else:
			glass_dewdrop_node.queue_free()
		glass_dewdrop_node = null
	
	for slot_node: Node in pot_slots:
		if slot_node.has_method("expire_leaf_dewdrop"):
			slot_node.call("expire_leaf_dewdrop")

func _try_spawn_random_falling_petal() -> void:
	var bloomed_slots: Array[Node] = []
	for slot_node: Node in pot_slots:
		if slot_node.has_method("is_plant_bloomed") and bool(slot_node.call("is_plant_bloomed")):
			bloomed_slots.append(slot_node)
	
	if bloomed_slots.is_empty():
		return
	
	bloomed_slots.shuffle()
	for slot_node: Node in bloomed_slots:
		if bool(slot_node.call("spawn_falling_petal")):
			break
