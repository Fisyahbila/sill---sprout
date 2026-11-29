extends Control

## Window 1: Papan Puzzle 2048 (Grid 5x5) dengan Mode A (Pembibitan) & Mode B (Siklus Cuaca),
## Auto-Harvest, Booster Dewdrop (sapu 3x3 tengah), dan deteksi kondisi Stuck.

const COZY := preload("res://scripts/CozyTheme.gd")
const TILE_SCENE: PackedScene = preload("res://scenes/puzzle/Tile.tscn")
const GRID_SIZE: int = 5
const TILE_SIZE: float = 88.0
const TILE_GAP: float = 10.0
const BOARD_PADDING: float = 14.0
const SLIDE_DURATION: float = 0.12

const MODE_NURSERY: String = "nursery"
const MODE_WEATHER: String = "weather"
const HARVEST_LEVEL_NURSERY: int = 64
const HARVEST_LEVEL_WEATHER: int = 32
const SWIPE_MIN_DISTANCE: float = 40.0

@onready var desk_bg_tex: TextureRect = $DeskBgTex
@onready var left_column_panel: PanelContainer = $MainLayout/LeftColumn
@onready var sidebar_bg_tex: TextureRect = $MainLayout/LeftColumn/SidebarBgTex
@onready var mode_a_button: Button = $MainLayout/LeftColumn/Margin/ContentVBox/ModeSection/ModeAButton
@onready var mode_a_icon_rect: TextureRect = $MainLayout/LeftColumn/Margin/ContentVBox/ModeSection/ModeAButton/IconRect
@onready var mode_b_button: Button = $MainLayout/LeftColumn/Margin/ContentVBox/ModeSection/ModeBButton
@onready var mode_b_icon_rect: TextureRect = $MainLayout/LeftColumn/Margin/ContentVBox/ModeSection/ModeBButton/IconRect
@onready var mode_desc_label: Label = $MainLayout/LeftColumn/Margin/ContentVBox/ModeSection/ModeDescLabel

@onready var seedlings_label: Label = $MainLayout/LeftColumn/Margin/ContentVBox/InventorySection/SeedlingsLabel
@onready var rain_label: Label = $MainLayout/LeftColumn/Margin/ContentVBox/InventorySection/RainLabel
@onready var sun_label: Label = $MainLayout/LeftColumn/Margin/ContentVBox/InventorySection/SunLabel
@onready var dewdrops_label: Label = $MainLayout/LeftColumn/Margin/ContentVBox/InventorySection/DewdropsLabel
@onready var harvest_feedback_label: Label = $MainLayout/LeftColumn/Margin/ContentVBox/InventorySection/HarvestFeedbackLabel

@onready var dewdrop_button: Button = $MainLayout/LeftColumn/Margin/ContentVBox/BoosterSection/DewdropButton
@onready var dewdrop_icon_rect: TextureRect = $MainLayout/LeftColumn/Margin/ContentVBox/BoosterSection/DewdropButton/IconRect

@onready var board_frame: Panel = $MainLayout/CenterColumn/BoardFrame
@onready var grid_bg_layer: Control = $MainLayout/CenterColumn/BoardFrame/GridBgLayer
@onready var tiles_layer: Control = $MainLayout/CenterColumn/BoardFrame/TilesLayer
@onready var stuck_overlay: Control = $MainLayout/CenterColumn/BoardFrame/StuckOverlay

var current_mode: String = MODE_NURSERY
var is_animating: bool = false
var visual_tiles: Array = [] # 2D Array [r][c] menyimpan referensi Node Tile
var _touch_active: bool = false
var _touch_index: int = -1
var _touch_start_pos: Vector2 = Vector2.ZERO
var _swipe_triggered: bool = false

func _ready() -> void:
	board_frame.add_theme_stylebox_override("panel", COZY.make_box(COZY.PANEL_BG, COZY.BORDER, 3, 14, 0.0))
	var sidebar_tex: Texture2D = GameDatabase.get_ui_texture("panel_sidebar_puzzle")
	if sidebar_tex != null:
		sidebar_bg_tex.texture = sidebar_tex
		sidebar_bg_tex.visible = true
		left_column_panel.add_theme_stylebox_override("panel", StyleBoxEmpty.new())
	var desk_tex: Texture2D = GameDatabase.get_environment_texture("bg_puzzle_desk")
	if desk_tex != null:
		desk_bg_tex.texture = desk_tex
		desk_bg_tex.visible = true
	var dew_tex: Texture2D = GameDatabase.get_ui_texture("dewdrop")
	if dew_tex != null:
		dewdrop_button.icon = null
		dewdrop_icon_rect.texture = dew_tex
		dewdrop_icon_rect.visible = true
	var mode_a_tex: Texture2D = GameDatabase.get_tile_texture("nursery", 64)
	if mode_a_tex != null:
		mode_a_button.icon = null
		mode_a_icon_rect.texture = mode_a_tex
		mode_a_icon_rect.visible = true
	var mode_b_tex: Texture2D = GameDatabase.get_tile_texture("water", 32)
	if mode_b_tex != null:
		mode_b_button.icon = null
		mode_b_icon_rect.texture = mode_b_tex
		mode_b_icon_rect.visible = true
	
	var dew_normal: StyleBoxFlat = COZY.make_box(COZY.BUTTON_BG, COZY.BORDER, 2, 10, 5.0)
	dew_normal.content_margin_left = 30.0
	dew_normal.content_margin_right = 10.0
	var dew_hover: StyleBoxFlat = COZY.make_box(COZY.BUTTON_HOVER, COZY.BORDER, 2, 10, 5.0)
	dew_hover.content_margin_left = 30.0
	dew_hover.content_margin_right = 10.0
	var dew_pressed: StyleBoxFlat = COZY.make_box(COZY.BUTTON_PRESSED, COZY.BORDER, 2, 10, 5.0)
	dew_pressed.content_margin_left = 30.0
	dew_pressed.content_margin_right = 10.0
	var dew_disabled: StyleBoxFlat = COZY.make_box(COZY.BUTTON_DISABLED, Color(COZY.BORDER, 0.45), 2, 10, 5.0)
	dew_disabled.content_margin_left = 30.0
	dew_disabled.content_margin_right = 10.0
	dewdrop_button.add_theme_stylebox_override("normal", dew_normal)
	dewdrop_button.add_theme_stylebox_override("hover", dew_hover)
	dewdrop_button.add_theme_stylebox_override("pressed", dew_pressed)
	dewdrop_button.add_theme_stylebox_override("hover_pressed", dew_pressed)
	dewdrop_button.add_theme_stylebox_override("disabled", dew_disabled)
	_init_visual_grid_array()
	_build_board_background_cells()
	
	mode_a_button.focus_mode = Control.FOCUS_NONE
	mode_b_button.focus_mode = Control.FOCUS_NONE
	dewdrop_button.focus_mode = Control.FOCUS_NONE
	
	mode_a_button.pressed.connect(func() -> void: _switch_mode(MODE_NURSERY))
	mode_b_button.pressed.connect(func() -> void: _switch_mode(MODE_WEATHER))
	dewdrop_button.pressed.connect(_on_dewdrop_button_pressed)
	
	if not GameState.inventory_updated.is_connected(_on_inventory_updated):
		GameState.inventory_updated.connect(_on_inventory_updated)
	
	_ensure_initial_boards_seeded()
	_refresh_mode_ui()
	_on_inventory_updated()
	_rebuild_visual_board_from_state()
	_update_stuck_state()

func _input(event: InputEvent) -> void:
	if not is_visible_in_tree():
		return
	
	# Jangan gerakkan papan jika MainMenu atau ada popup yang sedang terbuka
	var main_menu_node: CanvasItem = get_tree().root.find_child("MainMenu", true, false) as CanvasItem
	if main_menu_node != null and main_menu_node.visible:
		return
	var popup_layer: Node = get_tree().root.find_child("PopupLayer", true, false)
	if popup_layer != null:
		for child: Node in popup_layer.get_children():
			if child is CanvasItem and (child as CanvasItem).visible:
				return
	
	if event is InputEventKey:
		var key_event: InputEventKey = event as InputEventKey
		if is_animating or not key_event.pressed or key_event.echo:
			if key_event.keycode in [KEY_UP, KEY_DOWN, KEY_LEFT, KEY_RIGHT]:
				get_viewport().set_input_as_handled()
			return
		
		if key_event.keycode in [KEY_W, KEY_UP] or key_event.physical_keycode in [KEY_W, KEY_UP]:
			_attempt_move(Vector2i(0, -1))
			get_viewport().set_input_as_handled()
		elif key_event.keycode in [KEY_S, KEY_DOWN] or key_event.physical_keycode in [KEY_S, KEY_DOWN]:
			_attempt_move(Vector2i(0, 1))
			get_viewport().set_input_as_handled()
		elif key_event.keycode in [KEY_A, KEY_LEFT] or key_event.physical_keycode in [KEY_A, KEY_LEFT]:
			_attempt_move(Vector2i(-1, 0))
			get_viewport().set_input_as_handled()
		elif key_event.keycode in [KEY_D, KEY_RIGHT] or key_event.physical_keycode in [KEY_D, KEY_RIGHT]:
			_attempt_move(Vector2i(1, 0))
			get_viewport().set_input_as_handled()
	
	elif event is InputEventScreenTouch:
		var touch_event: InputEventScreenTouch = event as InputEventScreenTouch
		if touch_event.pressed:
			if _is_point_on_interactive_ui(touch_event.position):
				return
			_touch_active = true
			_touch_index = touch_event.index
			_touch_start_pos = touch_event.position
			_swipe_triggered = false
		elif _touch_active and touch_event.index == _touch_index:
			if not _swipe_triggered and not is_animating:
				var delta: Vector2 = touch_event.position - _touch_start_pos
				if delta.length() >= SWIPE_MIN_DISTANCE:
					_trigger_swipe_from_delta(delta)
					get_viewport().set_input_as_handled()
			_touch_active = false
			_touch_index = -1
			_swipe_triggered = false
	
	elif event is InputEventScreenDrag:
		var drag_event: InputEventScreenDrag = event as InputEventScreenDrag
		if _touch_active and not _swipe_triggered and drag_event.index == _touch_index:
			if is_animating:
				return
			var delta: Vector2 = drag_event.position - _touch_start_pos
			if delta.length() >= SWIPE_MIN_DISTANCE:
				_swipe_triggered = true
				_trigger_swipe_from_delta(delta)
				get_viewport().set_input_as_handled()

func _trigger_swipe_from_delta(delta: Vector2) -> void:
	if absf(delta.x) > absf(delta.y):
		_attempt_move(Vector2i(1, 0) if delta.x > 0.0 else Vector2i(-1, 0))
	else:
		_attempt_move(Vector2i(0, 1) if delta.y > 0.0 else Vector2i(0, -1))

func _is_point_on_interactive_ui(screen_pos: Vector2) -> bool:
	for ctrl: Control in [mode_a_button, mode_b_button, dewdrop_button]:
		if ctrl != null and ctrl.is_visible_in_tree() and ctrl.get_global_rect().has_point(screen_pos):
			return true
	var hud_root: Node = get_tree().root.find_child("HUDRoot", true, false)
	if hud_root != null:
		for sub_name: String in ["SwitchScreenButton", "InventoryButton", "ShopButton", "CatalogButton", "SettingsButton"]:
			var btn: Control = hud_root.find_child(sub_name, true, false) as Control
			if btn != null and btn.is_visible_in_tree() and btn.get_global_rect().has_point(screen_pos):
				return true
	return false

func _init_visual_grid_array() -> void:
	visual_tiles.clear()
	for r in range(GRID_SIZE):
		var row: Array = []
		for c in range(GRID_SIZE):
			row.append(null)
		visual_tiles.append(row)

func _build_board_background_cells() -> void:
	for child: Node in grid_bg_layer.get_children():
		child.queue_free()
	
	for r in range(GRID_SIZE):
		for c in range(GRID_SIZE):
			var cell_bg: Panel = Panel.new()
			cell_bg.size = Vector2(TILE_SIZE, TILE_SIZE)
			cell_bg.position = _grid_to_pixel(r, c)
			cell_bg.add_theme_stylebox_override("panel", COZY.make_box(COZY.TRACK_BG, Color(COZY.BORDER, 0.45), 1, 8, 0.0))
			cell_bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
			grid_bg_layer.add_child(cell_bg)

func _grid_to_pixel(row: int, col: int) -> Vector2:
	var x: float = BOARD_PADDING + float(col) * (TILE_SIZE + TILE_GAP)
	var y: float = BOARD_PADDING + float(row) * (TILE_SIZE + TILE_GAP)
	return Vector2(x, y)

func _ensure_initial_boards_seeded() -> void:
	var changed: bool = false
	if _is_grid_completely_empty(MODE_NURSERY):
		_spawn_random_tile_in_state(MODE_NURSERY)
		_spawn_random_tile_in_state(MODE_NURSERY)
		changed = true
	if _is_grid_completely_empty(MODE_WEATHER):
		_spawn_random_tile_in_state(MODE_WEATHER)
		_spawn_random_tile_in_state(MODE_WEATHER)
		changed = true
	if changed:
		SaveManager.save_game()

func _is_grid_completely_empty(mode: String) -> bool:
	for r in range(GRID_SIZE):
		for c in range(GRID_SIZE):
			if not _is_cell_empty(mode, r, c):
				return false
	return true

func _is_cell_empty(mode: String, r: int, c: int) -> bool:
	if mode == MODE_NURSERY:
		return int(GameState.nursery_grid[r][c]) <= 0
	else:
		var cell: Dictionary = GameState.weather_grid[r][c]
		return int(cell.get("level", 0)) <= 0 or str(cell.get("type", "")).is_empty()

func _get_cell_data(mode: String, r: int, c: int) -> Dictionary:
	if mode == MODE_NURSERY:
		var lvl: int = int(GameState.nursery_grid[r][c])
		if lvl <= 0:
			return {"type": "", "level": 0}
		return {"type": "nursery", "level": lvl}
	else:
		var cell: Dictionary = GameState.weather_grid[r][c]
		var lvl: int = int(cell.get("level", 0))
		var t: String = str(cell.get("type", ""))
		if lvl <= 0 or t.is_empty():
			return {"type": "", "level": 0}
		return {"type": t, "level": lvl}

func _set_cell_data(mode: String, r: int, c: int, tile_type: String, level: int) -> void:
	if mode == MODE_NURSERY:
		GameState.nursery_grid[r][c] = level if level > 0 else 0
	else:
		if level <= 0 or tile_type.is_empty():
			GameState.weather_grid[r][c] = {"type": "", "level": 0}
		else:
			GameState.weather_grid[r][c] = {"type": tile_type, "level": level}

func _spawn_random_tile_in_state(mode: String) -> Vector2i:
	var empty_cells: Array[Vector2i] = []
	for r in range(GRID_SIZE):
		for c in range(GRID_SIZE):
			if _is_cell_empty(mode, r, c):
				empty_cells.append(Vector2i(r, c))
	
	if empty_cells.is_empty():
		return Vector2i(-1, -1)
	
	var chosen: Vector2i = empty_cells[randi() % empty_cells.size()]
	if mode == MODE_NURSERY:
		_set_cell_data(MODE_NURSERY, chosen.x, chosen.y, "nursery", 2)
	else:
		var weather_type: String = "water" if (randi() % 2 == 0) else "sun"
		_set_cell_data(MODE_WEATHER, chosen.x, chosen.y, weather_type, 2)
	return chosen

func _switch_mode(new_mode: String) -> void:
	if is_animating or current_mode == new_mode:
		return
	AudioManager.play_sfx("ui_click")
	current_mode = new_mode
	_refresh_mode_ui()
	_rebuild_visual_board_from_state()
	_update_stuck_state()

func _refresh_mode_ui() -> void:
	var is_nursery: bool = (current_mode == MODE_NURSERY)
	mode_a_button.disabled = false
	mode_b_button.disabled = false
	mode_desc_label.text = ""
	mode_desc_label.visible = false
	
	var active_box: StyleBoxFlat = COZY.make_box(Color("#B8D4AE"), Color("#4A3728"), 3, 10, 5.0)
	active_box.content_margin_left = 30.0
	active_box.content_margin_right = 10.0
	var inactive_box: StyleBoxFlat = COZY.make_box(Color("#FAF3E6"), Color("#8C6D53"), 2, 10, 5.0)
	inactive_box.content_margin_left = 30.0
	inactive_box.content_margin_right = 10.0
	var inactive_hover: StyleBoxFlat = COZY.make_box(Color("#F3E4CC"), Color("#4A3728"), 2, 10, 5.0)
	inactive_hover.content_margin_left = 30.0
	inactive_hover.content_margin_right = 10.0
	
	var active_btn: Button = mode_a_button if is_nursery else mode_b_button
	var inactive_btn: Button = mode_b_button if is_nursery else mode_a_button
	
	for st_name: String in ["normal", "hover", "pressed", "hover_pressed"]:
		active_btn.add_theme_stylebox_override(st_name, active_box)
	for col_name: String in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
		active_btn.add_theme_color_override(col_name, Color("#2A1E14"))
	
	inactive_btn.add_theme_stylebox_override("normal", inactive_box)
	inactive_btn.add_theme_stylebox_override("hover", inactive_hover)
	inactive_btn.add_theme_stylebox_override("pressed", active_box)
	for col_name: String in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
		inactive_btn.add_theme_color_override(col_name, Color("#4A3728"))

func _on_inventory_updated() -> void:
	_ensure_initial_boards_seeded()
	seedlings_label.text = "Ready Seedlings: %d" % GameState.seedlings_ready
	rain_label.text = "Rain Clouds: %d" % GameState.rain_clouds
	sun_label.text = "Full Suns: %d" % GameState.full_suns
	dewdrops_label.text = "Dewdrops: %d" % GameState.dewdrops
	dewdrop_button.disabled = (GameState.dewdrops <= 0)
	if dewdrop_icon_rect != null:
		dewdrop_icon_rect.modulate = Color(1, 1, 1, 0.45) if dewdrop_button.disabled else Color(1, 1, 1, 1)
	if not is_animating:
		_rebuild_visual_board_from_state()
	_update_stuck_state()

func _rebuild_visual_board_from_state() -> void:
	for child: Node in tiles_layer.get_children():
		child.queue_free()
	
	_init_visual_grid_array()
	
	for r in range(GRID_SIZE):
		for c in range(GRID_SIZE):
			var data: Dictionary = _get_cell_data(current_mode, r, c)
			var lvl: int = int(data.get("level", 0))
			var t_type: String = str(data.get("type", ""))
			if lvl > 0 and not t_type.is_empty():
				var tile_node: Control = _create_tile_node(t_type, lvl, r, c)
				visual_tiles[r][c] = tile_node

func _create_tile_node(tile_type: String, level: int, row: int, col: int) -> Control:
	var tile_node: Control = TILE_SCENE.instantiate() as Control
	tiles_layer.add_child(tile_node)
	tile_node.position = _grid_to_pixel(row, col)
	tile_node.call("setup_tile", tile_type, level)
	return tile_node

func _attempt_move(dir: Vector2i) -> void:
	if is_animating or _is_board_stuck(current_mode):
		return
	
	# Simpan daftar pergerakan: {from: Vector2i, to: Vector2i, merged: bool, new_level: int, type: String, harvested: bool}
	var move_ops: Array[Dictionary] = []
	var any_moved: bool = false
	var harvest_Level: int = HARVEST_LEVEL_NURSERY if current_mode == MODE_NURSERY else HARVEST_LEVEL_WEATHER
	
	for line_idx in range(GRID_SIZE):
		var coords: Array[Vector2i] = _get_line_coords(line_idx, dir)
		var line_entries: Array[Dictionary] = []
		
		for pos: Vector2i in coords:
			var cell_data: Dictionary = _get_cell_data(current_mode, pos.x, pos.y)
			if int(cell_data.get("level", 0)) > 0:
				line_entries.append({
					"from": pos,
					"type": str(cell_data["type"]),
					"level": int(cell_data["level"])
				})
		
		var target_Slots: Array[Dictionary] = []
		var idx: int = 0
		while idx < line_entries.size():
			var curr: Dictionary = line_entries[idx]
			if idx + 1 < line_entries.size():
				var nxt: Dictionary = line_entries[idx + 1]
				if curr["type"] == nxt["type"] and curr["level"] == nxt["level"]:
					var merged_level: int = int(curr["level"]) * 2
					var is_harvest: bool = (merged_level >= harvest_Level)
					target_Slots.append({
						"type": curr["type"],
						"level": merged_level,
						"sources": [curr["from"], nxt["from"]],
						"merged": true,
						"harvested": is_harvest
					})
					idx += 2
					continue
			
			target_Slots.append({
				"type": curr["type"],
				"level": curr["level"],
				"sources": [curr["from"]],
				"merged": false,
				"harvested": false
			})
			idx += 1
		
		# Bersihkan baris/kolom di state
		for pos: Vector2i in coords:
			_set_cell_data(current_mode, pos.x, pos.y, "", 0)
		
		# Tulis hasil ke state (kecuali yang auto-harvest, ia tetap di-tween ke slot target lalu dipanen)
		for slot_i in range(target_Slots.size()):
			var slot_info: Dictionary = target_Slots[slot_i]
			var dest_pos: Vector2i = coords[slot_i]
			var sources: Array = slot_info["sources"]
			
			for s_pos: Vector2i in sources:
				if s_pos != dest_pos:
					any_moved = true
			if bool(slot_info["merged"]):
				any_moved = true
			
			if not bool(slot_info["harvested"]):
				_set_cell_data(current_mode, dest_pos.x, dest_pos.y, str(slot_info["type"]), int(slot_info["level"]))
			
			move_ops.append({
				"dest": dest_pos,
				"sources": sources,
				"type": str(slot_info["type"]),
				"level": int(slot_info["level"]),
				"merged": bool(slot_info["merged"]),
				"harvested": bool(slot_info["harvested"])
			})
	
	if not any_moved:
		return
	
	is_animating = true
	AudioManager.play_sfx("slide")
	_animate_turn(move_ops)

func _get_line_coords(line_idx: int, dir: Vector2i) -> Array[Vector2i]:
	var coords: Array[Vector2i] = []
	if dir == Vector2i(0, -1): # Up
		for r in range(GRID_SIZE):
			coords.append(Vector2i(r, line_idx))
	elif dir == Vector2i(0, 1): # Down
		for r in range(GRID_SIZE - 1, -1, -1):
			coords.append(Vector2i(r, line_idx))
	elif dir == Vector2i(-1, 0): # Left
		for c in range(GRID_SIZE):
			coords.append(Vector2i(line_idx, c))
	elif dir == Vector2i(1, 0): # Right
		for c in range(GRID_SIZE - 1, -1, -1):
			coords.append(Vector2i(line_idx, c))
	return coords

func _animate_turn(move_ops: Array[Dictionary]) -> void:
	var old_visual: Array = visual_tiles.duplicate(true)
	_init_visual_grid_array()
	
	var slide_tween: Tween = create_tween().set_parallel(true)
	var has_tween_step: bool = false
	
	for op: Dictionary in move_ops:
		var dest: Vector2i = op["dest"]
		var dest_px: Vector2 = _grid_to_pixel(dest.x, dest.y)
		var sources: Array = op["sources"]
		
		for s_pos: Vector2i in sources:
			var tile_node: Control = old_visual[s_pos.x][s_pos.y]
			if tile_node != null:
				has_tween_step = true
				slide_tween.tween_property(tile_node, "position", dest_px, SLIDE_DURATION).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	
	if not has_tween_step:
		_finalize_turn(move_ops, old_visual)
	else:
		slide_tween.chain().tween_callback(func() -> void: _finalize_turn(move_ops, old_visual))

func _finalize_turn(move_ops: Array[Dictionary], old_visual: Array) -> void:
	var harvested_notes: Array[String] = []
	
	for op: Dictionary in move_ops:
		var dest: Vector2i = op["dest"]
		var sources: Array = op["sources"]
		var is_merged: bool = bool(op["merged"])
		var is_harvested: bool = bool(op["harvested"])
		var t_type: String = str(op["type"])
		var lvl: int = int(op["level"])
		
		if not is_merged:
			var s0: Vector2i = sources[0]
			var kept_node: Control = old_visual[s0.x][s0.y]
			visual_tiles[dest.x][dest.y] = kept_node
		else:
			for s_pos: Vector2i in sources:
				var old_node: Control = old_visual[s_pos.x][s_pos.y]
				if old_node != null:
					old_node.queue_free()
			
			var new_tile: Control = _create_tile_node(t_type, lvl, dest.x, dest.y)
			if is_harvested:
				# Auto-Harvest: tile langsung terangkat dan masuk ke GameState
				_apply_auto_harvest_reward(t_type, harvested_notes)
				new_tile.call("play_harvest_and_free")
				visual_tiles[dest.x][dest.y] = null
			else:
				new_tile.call("play_merge_pulse")
				visual_tiles[dest.x][dest.y] = new_tile
	
	# Spawn 1 tile baru di petak kosong
	var spawned_pos: Vector2i = _spawn_random_tile_in_state(current_mode)
	if spawned_pos.x >= 0:
		var spawned_data: Dictionary = _get_cell_data(current_mode, spawned_pos.x, spawned_pos.y)
		var spawned_node: Control = _create_tile_node(str(spawned_data["type"]), int(spawned_data["level"]), spawned_pos.x, spawned_pos.y)
		spawned_node.call("play_spawn_anim")
		visual_tiles[spawned_pos.x][spawned_pos.y] = spawned_node
	
	if not harvested_notes.is_empty():
		AudioManager.play_sfx("chime")
		harvest_feedback_label.text = "Auto-Harvested: " + ", ".join(harvested_notes) + "!"
		GameState.inventory_updated.emit()
	
	SaveManager.save_game()
	_update_stuck_state()
	is_animating = false

func _apply_auto_harvest_reward(tile_type: String, notes: Array[String]) -> void:
	if tile_type == "nursery":
		GameState.seedlings_ready += 1
		notes.append("+1 Ready Seedling")
	elif tile_type == "water":
		GameState.rain_clouds += 1
		notes.append("+1 Rain Cloud")
	elif tile_type == "sun":
		GameState.full_suns += 1
		notes.append("+1 Full Sun")

func _on_dewdrop_button_pressed() -> void:
	if is_animating or GameState.dewdrops <= 0:
		return
	
	# Sapu bersih area 3x3 di tengah grid (baris 1..3, kolom 1..3)
	var cleared_any: bool = false
	for r in range(1, 4):
		for c in range(1, 4):
			if not _is_cell_empty(current_mode, r, c):
				_set_cell_data(current_mode, r, c, "", 0)
				cleared_any = true
				var node: Control = visual_tiles[r][c]
				if node != null:
					node.call("play_clear_and_free")
					visual_tiles[r][c] = null
	
	# Fallback apabila area 3x3 tengah kebetulan kosong tapi pemain menekan tombol: hapus semua tile level 2
	if not cleared_any:
		for r in range(GRID_SIZE):
			for c in range(GRID_SIZE):
				var cell_data: Dictionary = _get_cell_data(current_mode, r, c)
				if int(cell_data.get("level", 0)) == 2:
					_set_cell_data(current_mode, r, c, "", 0)
					cleared_any = true
					var node: Control = visual_tiles[r][c]
					if node != null:
						node.call("play_clear_and_free")
						visual_tiles[r][c] = null
	
	if not cleared_any:
		harvest_feedback_label.text = "Board is already clear!"
		return
	
	# Jika seluruh papan menjadi kosong setelah disapu, munculkan 1 tile awal agar tetap bisa dimainkan
	if _is_grid_completely_empty(current_mode):
		var sp: Vector2i = _spawn_random_tile_in_state(current_mode)
		if sp.x >= 0:
			var sd: Dictionary = _get_cell_data(current_mode, sp.x, sp.y)
			var sn: Control = _create_tile_node(str(sd["type"]), int(sd["level"]), sp.x, sp.y)
			sn.call("play_spawn_anim")
			visual_tiles[sp.x][sp.y] = sn
	
	GameState.dewdrops -= 1
	AudioManager.play_sfx("dewdrop")
	harvest_feedback_label.text = "Morning Dew cleared the center 3x3 area!"
	GameState.inventory_updated.emit()
	SaveManager.save_game()
	_update_stuck_state()

func _has_valid_moves(mode: String) -> bool:
	for r in range(GRID_SIZE):
		for c in range(GRID_SIZE):
			if _is_cell_empty(mode, r, c):
				return true
	
	for r in range(GRID_SIZE):
		for c in range(GRID_SIZE):
			var curr: Dictionary = _get_cell_data(mode, r, c)
			if c + 1 < GRID_SIZE:
				var right: Dictionary = _get_cell_data(mode, r, c + 1)
				if curr["type"] == right["type"] and curr["level"] == right["level"]:
					return true
			if r + 1 < GRID_SIZE:
				var down: Dictionary = _get_cell_data(mode, r + 1, c)
				if curr["type"] == down["type"] and curr["level"] == down["level"]:
					return true
	return false

func _is_board_stuck(mode: String) -> bool:
	return (not _has_valid_moves(mode)) and (GameState.dewdrops <= 0)

func _update_stuck_state() -> void:
	if stuck_overlay != null:
		stuck_overlay.visible = _is_board_stuck(current_mode)
