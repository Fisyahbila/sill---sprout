extends Control

## Popup Buku Katalog (CatalogPopup): Menampilkan 5 spesies tanaman dan 5 jenis pot.
## Item belum terbuka tampil sebagai siluet gelap; item terbuka tampil berwarna lengkap dengan info kebutuhan Air & Matahari.

const SILHOUETTE_COLOR: Color = Color(0.16, 0.16, 0.18, 1.0)

@onready var progress_summary_label: Label = $Panel/Margin/VBox/HeaderBox/ProgressSummaryLabel
@onready var plants_grid: HBoxContainer = $Panel/Margin/VBox/PlantsSection/PlantsGrid
@onready var pots_grid: HBoxContainer = $Panel/Margin/VBox/PotsSection/PotsGrid
@onready var close_button: Button = $Panel/Margin/VBox/FooterBox/CloseButton

var _plant_cards: Dictionary = {}
var _pot_cards: Dictionary = {}

func _ready() -> void:
	close_button.focus_mode = Control.FOCUS_NONE
	close_button.pressed.connect(hide)
	
	_build_catalog_cards()
	
	if not GameState.catalog_updated.is_connected(_refresh_catalog_ui):
		GameState.catalog_updated.connect(_refresh_catalog_ui)
	
	visibility_changed.connect(func() -> void:
		if visible:
			_refresh_catalog_ui()
	)
	_refresh_catalog_ui()

func _input(event: InputEvent) -> void:
	if not is_visible_in_tree():
		return
	if event is InputEventKey:
		var key_event: InputEventKey = event as InputEventKey
		if key_event.keycode in [KEY_UP, KEY_DOWN, KEY_LEFT, KEY_RIGHT]:
			get_viewport().set_input_as_handled()

func _build_catalog_cards() -> void:
	for child: Node in plants_grid.get_children():
		child.queue_free()
	for child: Node in pots_grid.get_children():
		child.queue_free()
	
	_plant_cards.clear()
	_pot_cards.clear()
	
	for species_id: String in GameDatabase.PLANT_ORDER:
		var card_info: Dictionary = _create_card_widget(plants_grid, Vector2(142, 168))
		_plant_cards[species_id] = card_info
	
	for pot_id: String in GameDatabase.POT_ORDER:
		var card_info: Dictionary = _create_card_widget(pots_grid, Vector2(142, 148))
		_pot_cards[pot_id] = card_info

func _create_card_widget(parent_container: Container, min_size: Vector2) -> Dictionary:
	var panel: PanelContainer = PanelContainer.new()
	panel.custom_minimum_size = min_size
	panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	parent_container.add_child(panel)
	
	var vbox: VBoxContainer = VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 6)
	vbox.alignment = BoxContainer.ALIGNMENT_CENTER
	panel.add_child(vbox)
	
	var swatch: ColorRect = ColorRect.new()
	swatch.custom_minimum_size = Vector2(0, 56)
	vbox.add_child(swatch)
	
	var swatch_badge: Label = Label.new()
	swatch_badge.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	swatch_badge.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	swatch_badge.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	swatch_badge.add_theme_font_size_override("font_size", 12)
	swatch.add_child(swatch_badge)
	
	var name_lbl: Label = Label.new()
	name_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	name_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	name_lbl.add_theme_font_size_override("font_size", 13)
	vbox.add_child(name_lbl)
	
	var detail_lbl: Label = Label.new()
	detail_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	detail_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	detail_lbl.add_theme_font_size_override("font_size", 10)
	vbox.add_child(detail_lbl)
	
	return {
		"swatch": swatch,
		"badge": swatch_badge,
		"name_label": name_lbl,
		"detail_label": detail_lbl
	}

func _refresh_catalog_ui() -> void:
	if not is_node_ready():
		return
	
	var unlocked_plant_count: int = GameState.unlocked_plants.size()
	var total_plant_count: int = GameDatabase.PLANT_ORDER.size()
	var unlocked_pot_count: int = GameState.unlocked_pots.size()
	var total_pot_count: int = GameDatabase.POT_ORDER.size()
	
	progress_summary_label.text = "Tanaman Mekar: %d/%d  |  Koleksi Pot: %d/%d" % [
		unlocked_plant_count, total_plant_count, unlocked_pot_count, total_pot_count
	]
	
	for species_id: String in GameDatabase.PLANT_ORDER:
		var card: Dictionary = _plant_cards[species_id]
		var p_data: Dictionary = GameDatabase.get_plant_data(species_id)
		var is_unlocked: bool = GameState.unlocked_plants.has(species_id)
		
		var swatch: ColorRect = card["swatch"]
		var badge: Label = card["badge"]
		var name_lbl: Label = card["name_label"]
		var detail_lbl: Label = card["detail_label"]
		
		if is_unlocked:
			swatch.color = p_data.get("color", Color(0.5, 0.75, 0.5))
			badge.text = "MEKAR"
			badge.add_theme_color_override("font_color", Color(0.12, 0.14, 0.12))
			name_lbl.text = str(p_data.get("name", species_id))
			name_lbl.add_theme_color_override("font_color", Color(0.96, 0.94, 0.88))
			detail_lbl.text = "Air: %d | Surya: %d\n%s" % [
				int(p_data.get("water_needed", 1)),
				int(p_data.get("sun_needed", 1)),
				str(p_data.get("description", ""))
			]
			detail_lbl.add_theme_color_override("font_color", Color(0.84, 0.90, 0.82))
		else:
			swatch.color = SILHOUETTE_COLOR
			badge.text = "???"
			badge.add_theme_color_override("font_color", Color(0.55, 0.55, 0.60))
			name_lbl.text = "Spesies Terkunci"
			name_lbl.add_theme_color_override("font_color", Color(0.60, 0.60, 0.64))
			detail_lbl.text = "Rawat tanaman hingga mekar penuh untuk membuka"
			detail_lbl.add_theme_color_override("font_color", Color(0.52, 0.52, 0.56))
	
	for pot_id: String in GameDatabase.POT_ORDER:
		var card: Dictionary = _pot_cards[pot_id]
		var pot_data: Dictionary = GameDatabase.get_pot_data(pot_id)
		var is_unlocked: bool = GameState.unlocked_pots.has(pot_id)
		
		var swatch: ColorRect = card["swatch"]
		var badge: Label = card["badge"]
		var name_lbl: Label = card["name_label"]
		var detail_lbl: Label = card["detail_label"]
		
		if is_unlocked:
			swatch.color = pot_data.get("color", Color(0.78, 0.45, 0.33))
			badge.text = "TERBUKA"
			badge.add_theme_color_override("font_color", Color(0.14, 0.12, 0.10))
			name_lbl.text = str(pot_data.get("name", pot_id))
			name_lbl.add_theme_color_override("font_color", Color(0.96, 0.94, 0.88))
			var price: int = int(pot_data.get("price", 0))
			if price <= 0:
				detail_lbl.text = "Pot Awal Gratis\n(%s)" % str(pot_data.get("description", ""))
			else:
				detail_lbl.text = "Harga: %d Kelopak\n(%s)" % [price, str(pot_data.get("description", ""))]
			detail_lbl.add_theme_color_override("font_color", Color(0.88, 0.84, 0.78))
		else:
			swatch.color = SILHOUETTE_COLOR
			badge.text = "???"
			badge.add_theme_color_override("font_color", Color(0.55, 0.55, 0.60))
			name_lbl.text = "Pot Terkunci"
			name_lbl.add_theme_color_override("font_color", Color(0.60, 0.60, 0.64))
			detail_lbl.text = "Beli di Toko Pot untuk membuka"
			detail_lbl.add_theme_color_override("font_color", Color(0.52, 0.52, 0.56))
