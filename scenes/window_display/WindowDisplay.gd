extends Control

## Window 2: Ambang Jendela (5 Slot Pot, Drag-and-Drop Pot/Bibit/Air/Surya,
## Visual Siklus Pagi <-> Malam, Spawn Dewdrop + Anti Soft-Lock di Kaca, & Falling Petal).

const DRAG_TOKEN_SCRIPT: GDScript = preload("res://scripts/DragItemToken.gd")
const DEWDROP_SCENE: PackedScene = preload("res://scenes/window_display/Dewdrop.tscn")

const DAY_SKY_COLOR: Color = Color(0.76, 0.87, 0.92, 1.0)
const NIGHT_SKY_COLOR: Color = Color(0.18, 0.22, 0.36, 1.0)
const DAY_GLASS_TINT: Color = Color(0.96, 0.94, 0.86, 0.18)
const NIGHT_GLASS_TINT: Color = Color(0.14, 0.17, 0.30, 0.42)

const PETAL_CHECK_INTERVAL_MIN: float = 15.0
const PETAL_CHECK_INTERVAL_MAX: float = 55.0
const PLANT_DEWDROP_SPAWN_CHANCE: float = 0.50
const DEWDROP_EXPIRE_PROGRESS: float = 0.50

@onready var sky_rect: ColorRect = $EnvironmentLayer/SkyRect
@onready var celestial_body: ColorRect = $EnvironmentLayer/CelestialBody
@onready var celestial_label: Label = $EnvironmentLayer/CelestialBody/CelestialLabel
@onready var glass_tint_rect: ColorRect = $EnvironmentLayer/WindowFrame/GlassTintRect
@onready var glass_dewdrop_anchor: Control = $EnvironmentLayer/WindowFrame/GlassDewdropAnchor

@onready var dewdrop_count_label: Label = $WindowHeaderBar/HBox/DewdropCountLabel
@onready var petal_count_label: Label = $WindowHeaderBar/HBox/PetalCountLabel
@onready var phase_status_label: Label = $WindowHeaderBar/HBox/PhaseStatusLabel

@onready var slots_container: HBoxContainer = $SillArea/SlotsContainer
@onready var pots_token_box: HBoxContainer = $BottomTray/TrayMargin/TrayHBox/PotsSection/PotsTokenBox
@onready var care_token_box: HBoxContainer = $BottomTray/TrayMargin/TrayHBox/CareSection/CareTokenBox

var pot_slots: Array[Node] = []
var pot_tokens: Dictionary = {}
var seedling_token: Panel = null
var water_token: Panel = null
var sun_token: Panel = null

var glass_dewdrop_node: Node = null
var _sky_tween: Tween = null
var _petal_timer: float = 20.0
var _dewdrops_expired_this_morning: bool = false

func _ready() -> void:
	pot_slots.clear()
	for child: Node in slots_container.get_children():
		pot_slots.append(child)
	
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
	
	# Spawn Embun Pagi di awal hanya jika masih di paruh pertama Pagi (< 50% bar Pagi)
	if GameState.is_day and GameState.get_phase_progress() < DEWDROP_EXPIRE_PROGRESS:
		_spawn_morning_dewdrops()
	else:
		_dewdrops_expired_this_morning = true
	
	_reset_petal_timer()

func _input(event: InputEvent) -> void:
	if not is_visible_in_tree():
		return
	# Pastikan tombol Arrow tidak memicu fokus/efek apa pun di Window 2
	if event is InputEventKey:
		var key_event: InputEventKey = event as InputEventKey
		if key_event.keycode in [KEY_UP, KEY_DOWN, KEY_LEFT, KEY_RIGHT]:
			get_viewport().set_input_as_handled()

func _process(delta: float) -> void:
	# Hanguskan seluruh Embun Pagi yang belum diambil saat bar Pagi mencapai setengah (50%)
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

func _build_drag_tokens() -> void:
	for child: Node in pots_token_box.get_children():
		child.queue_free()
	for child: Node in care_token_box.get_children():
		child.queue_free()
	
	pot_tokens.clear()
	for pot_id: String in GameDatabase.POT_ORDER:
		var p_data: Dictionary = GameDatabase.get_pot_data(pot_id)
		var token: Panel = Panel.new()
		token.set_script(DRAG_TOKEN_SCRIPT)
		pots_token_box.add_child(token)
		token.call("configure_token", "pot", str(p_data.get("name", pot_id)), p_data.get("color", Color(0.78, 0.45, 0.33)), pot_id)
		pot_tokens[pot_id] = token
	
	seedling_token = Panel.new()
	seedling_token.set_script(DRAG_TOKEN_SCRIPT)
	care_token_box.add_child(seedling_token)
	seedling_token.call("configure_token", "seedling", "Tanaman Siap Pindah (Bibit RNG)", Color(0.45, 0.74, 0.48))
	
	water_token = Panel.new()
	water_token.set_script(DRAG_TOKEN_SCRIPT)
	care_token_box.add_child(water_token)
	water_token.call("configure_token", "water", "Awan Hujan (+1 Air)", Color(0.46, 0.72, 0.92))
	
	sun_token = Panel.new()
	sun_token.set_script(DRAG_TOKEN_SCRIPT)
	care_token_box.add_child(sun_token)
	sun_token.call("configure_token", "sun", "Matahari Penuh (+1 Surya)", Color(0.95, 0.76, 0.36))

func _on_inventory_updated() -> void:
	dewdrop_count_label.text = "Embun Pagi (Dewdrop): %d" % GameState.dewdrops
	petal_count_label.text = "Kelopak Jatuh: %d" % GameState.petals
	
	for pot_id: String in pot_tokens.keys():
		var token: Panel = pot_tokens[pot_id]
		var count: int = int(GameState.owned_pots.get(pot_id, 0))
		token.call("set_count", count)
		# Tampilkan pot di baki jika sudah pernah terbuka di katalog atau stok > 0
		token.visible = (count > 0) or GameState.unlocked_pots.has(pot_id)
	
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

func _on_time_phase_changed(is_day: bool) -> void:
	_apply_environment_phase(is_day, true)
	if is_day:
		_spawn_morning_dewdrops()

func _apply_environment_phase(is_day: bool, animate: bool) -> void:
	var target_sky: Color = DAY_SKY_COLOR if is_day else NIGHT_SKY_COLOR
	var target_tint: Color = DAY_GLASS_TINT if is_day else NIGHT_GLASS_TINT
	var target_celestial: Color = Color(0.98, 0.88, 0.48, 1.0) if is_day else Color(0.88, 0.92, 0.98, 1.0)
	
	celestial_label.text = "MATAHARI PAGI" if is_day else "BULAN MALAM"
	phase_status_label.text = "Suasana Jendela: Pagi Cerah" if is_day else "Suasana Jendela: Malam Tenang"
	
	if _sky_tween != null and _sky_tween.is_valid():
		_sky_tween.kill()
	
	if not animate:
		sky_rect.color = target_sky
		glass_tint_rect.color = target_tint
		celestial_body.color = target_celestial
	else:
		_sky_tween = create_tween().set_parallel(true)
		_sky_tween.tween_property(sky_rect, "color", target_sky, 2.0)
		_sky_tween.tween_property(glass_tint_rect, "color", target_tint, 2.0)
		_sky_tween.tween_property(celestial_body, "color", target_celestial, 2.0)

func _spawn_morning_dewdrops() -> void:
	_dewdrops_expired_this_morning = false
	
	# 1. Wajib spawn 1 Embun Pagi di titik khusus kaca jendela (Anti Soft-Lock walaupun ke-5 slot pot kosong)
	if not is_instance_valid(glass_dewdrop_node):
		var glass_drop: Control = DEWDROP_SCENE.instantiate() as Control
		glass_dewdrop_anchor.add_child(glass_drop)
		glass_drop.position = Vector2.ZERO
		glass_dewdrop_node = glass_drop
	
	# 2. Spawn Embun Pagi secara acak (50% chance) pada tanaman sehat yang sudah tertanam saat pergantian menuju Pagi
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
