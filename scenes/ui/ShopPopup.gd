extends Control

## Popup Toko Pot (ShopPopup): Membeli 5 variasi pot menggunakan Kelopak Jatuh (GameState.petals).

@onready var petals_balance_label: Label = $Panel/Margin/VBox/HeaderBox/PetalsBalanceLabel
@onready var items_container: VBoxContainer = $Panel/Margin/VBox/ScrollContainer/ItemsContainer
@onready var close_button: Button = $Panel/Margin/VBox/FooterBox/CloseButton

var _row_widgets: Dictionary = {}

func _ready() -> void:
	close_button.focus_mode = Control.FOCUS_NONE
	close_button.pressed.connect(hide)
	
	_build_shop_rows()
	
	if not GameState.inventory_updated.is_connected(_refresh_shop_ui):
		GameState.inventory_updated.connect(_refresh_shop_ui)
	if not GameState.window_slots_updated.is_connected(_refresh_shop_ui):
		GameState.window_slots_updated.connect(_refresh_shop_ui)
	
	visibility_changed.connect(func() -> void:
		if visible:
			_refresh_shop_ui()
	)
	_refresh_shop_ui()

func _input(event: InputEvent) -> void:
	if not is_visible_in_tree():
		return
	if event is InputEventKey:
		var key_event: InputEventKey = event as InputEventKey
		if key_event.keycode in [KEY_UP, KEY_DOWN, KEY_LEFT, KEY_RIGHT]:
			get_viewport().set_input_as_handled()

func _build_shop_rows() -> void:
	for child: Node in items_container.get_children():
		child.queue_free()
	_row_widgets.clear()
	
	for pot_id: String in GameDatabase.POT_ORDER:
		var pot_data: Dictionary = GameDatabase.get_pot_data(pot_id)
		var pot_name: String = str(pot_data.get("name", pot_id))
		var price: int = int(pot_data.get("price", 0))
		var desc: String = str(pot_data.get("description", ""))
		var pot_color: Color = pot_data.get("color", Color(0.78, 0.45, 0.33))
		
		var row_panel: PanelContainer = PanelContainer.new()
		row_panel.custom_minimum_size = Vector2(0, 66)
		items_container.add_child(row_panel)
		
		var hbox: HBoxContainer = HBoxContainer.new()
		hbox.add_theme_constant_override("separation", 14)
		row_panel.add_child(hbox)
		
		var swatch: ColorRect = ColorRect.new()
		swatch.custom_minimum_size = Vector2(48, 48)
		swatch.color = pot_color
		hbox.add_child(swatch)
		
		var pot_tex: Texture2D = GameDatabase.get_pot_texture(pot_id)
		if pot_tex != null:
			swatch.color = Color(1, 1, 1, 0)
			var icon_rect: TextureRect = TextureRect.new()
			icon_rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
			icon_rect.texture = pot_tex
			icon_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			icon_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			swatch.add_child(icon_rect)
		
		var info_vbox: VBoxContainer = VBoxContainer.new()
		info_vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		info_vbox.alignment = BoxContainer.ALIGNMENT_CENTER
		hbox.add_child(info_vbox)
		
		var title_lbl: Label = Label.new()
		title_lbl.text = pot_name
		title_lbl.add_theme_font_size_override("font_size", 15)
		info_vbox.add_child(title_lbl)
		
		var sub_lbl: Label = Label.new()
		sub_lbl.text = desc
		sub_lbl.add_theme_font_size_override("font_size", 11)
		sub_lbl.add_theme_color_override("font_color", Color("#8C6D53"))
		info_vbox.add_child(sub_lbl)
		
		var owned_lbl: Label = Label.new()
		owned_lbl.custom_minimum_size = Vector2(125, 0)
		owned_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		owned_lbl.add_theme_font_size_override("font_size", 12)
		hbox.add_child(owned_lbl)
		
		var buy_btn: Button = Button.new()
		buy_btn.custom_minimum_size = Vector2(140, 38)
		buy_btn.focus_mode = Control.FOCUS_NONE
		if price <= 0:
			buy_btn.text = "Gratis Awal"
			buy_btn.disabled = true
		else:
			buy_btn.text = "Beli (%d Kelopak)" % price
			buy_btn.pressed.connect(func() -> void: _on_buy_pot_pressed(pot_id))
		hbox.add_child(buy_btn)
		
		_row_widgets[pot_id] = {
			"owned_label": owned_lbl,
			"buy_button": buy_btn,
			"price": price
		}

func _count_pot_in_window_slots(pot_id: String) -> int:
	var used: int = 0
	for slot: Dictionary in GameState.window_slots:
		if str(slot.get("pot_id", "")) == pot_id:
			used += 1
	return used

func _refresh_shop_ui() -> void:
	if not is_node_ready():
		return
	
	petals_balance_label.text = "Kelopak Jatuh Anda: %d" % GameState.petals
	
	for pot_id: String in _row_widgets.keys():
		var w: Dictionary = _row_widgets[pot_id]
		var owned_lbl: Label = w["owned_label"]
		var buy_btn: Button = w["buy_button"]
		var price: int = int(w["price"])
		
		var in_bag: int = int(GameState.owned_pots.get(pot_id, 0))
		var in_sill: int = _count_pot_in_window_slots(pot_id)
		owned_lbl.text = "Stok: %d (Terpasang: %d)" % [in_bag, in_sill]
		
		if price <= 0:
			buy_btn.disabled = true
			buy_btn.text = "Paket Awal (5x)"
		else:
			buy_btn.disabled = (GameState.petals < price)
			buy_btn.text = "Beli (%d Kelopak)" % price

func _on_buy_pot_pressed(pot_id: String) -> void:
	var pot_data: Dictionary = GameDatabase.get_pot_data(pot_id)
	var price: int = int(pot_data.get("price", 0))
	if price <= 0 or GameState.petals < price:
		return
	
	GameState.petals -= price
	GameState.owned_pots[pot_id] = int(GameState.owned_pots.get(pot_id, 0)) + 1
	GameState.unlock_pot(pot_id)
	
	AudioManager.play_sfx("chime")
	GameState.inventory_updated.emit()
	SaveManager.save_game()
