extends Control

## Root utama:
## - MainMenu (layar awal saat game dibuka / setelah Reset Progres)
## - Switch-Screen (Window 1: Puzzle2048 <-> Window 2: WindowDisplay)
## - Top-Left HUD (Siklus Pagi/Malam, Switch-Screen, penghitung Embun & Kelopak)
## - Top-Right HUD (Tombol ikon visual langsung: Shop, Katalog, Settings dengan animasi hover/press halus)
## - PopupLayer (ShopPopup, CatalogPopup, SettingsPopup, MilestonePopup)

const COZY := preload("res://scripts/CozyTheme.gd")
const DAY_ICON_COLOR: Color = Color(0.98, 0.80, 0.36)
const NIGHT_ICON_COLOR: Color = Color(0.60, 0.68, 0.88)

@onready var screen_container: Control = $ScreenContainer
@onready var window_display: Control = $ScreenContainer/WindowDisplay
@onready var puzzle_2048: Control = $ScreenContainer/Puzzle2048
@onready var main_menu: Control = $MainMenuLayer/MainMenu

@onready var hud_root: Control = $TopHUD/HUDRoot
@onready var top_left_panel: PanelContainer = $TopHUD/HUDRoot/TopLeftPanel
@onready var hud_bg_tex: TextureRect = $TopHUD/HUDRoot/TopLeftPanel/HudBgTex
@onready var switch_screen_button: Button = $TopHUD/HUDRoot/TopLeftPanel/Margin/VBox/SwitchScreenButton
@onready var switch_screen_icon_rect: TextureRect = $TopHUD/HUDRoot/TopLeftPanel/Margin/VBox/SwitchScreenButton/IconRect
@onready var cycle_icon_tex: TextureRect = $TopHUD/HUDRoot/TopLeftPanel/Margin/VBox/CycleRow/CycleIconTex
@onready var cycle_icon: ColorRect = $TopHUD/HUDRoot/TopLeftPanel/Margin/VBox/CycleRow/CycleIcon
@onready var cycle_phase_label: Label = $TopHUD/HUDRoot/TopLeftPanel/Margin/VBox/CycleRow/CyclePhaseLabel
@onready var cycle_progress_bar: ProgressBar = $TopHUD/HUDRoot/TopLeftPanel/Margin/VBox/CycleRow/CycleProgressBar
@onready var dewdrop_icon_tex: TextureRect = $TopHUD/HUDRoot/TopLeftPanel/Margin/VBox/CounterRow/DewdropBox/DewdropIconTex
@onready var dewdrop_dot: ColorRect = $TopHUD/HUDRoot/TopLeftPanel/Margin/VBox/CounterRow/DewdropBox/DewdropDot
@onready var dewdrop_count_label: Label = $TopHUD/HUDRoot/TopLeftPanel/Margin/VBox/CounterRow/DewdropBox/DewdropCountLabel
@onready var petal_icon_tex: TextureRect = $TopHUD/HUDRoot/TopLeftPanel/Margin/VBox/CounterRow/PetalBox/PetalIconTex
@onready var petal_dot: ColorRect = $TopHUD/HUDRoot/TopLeftPanel/Margin/VBox/CounterRow/PetalBox/PetalDot
@onready var petal_count_label: Label = $TopHUD/HUDRoot/TopLeftPanel/Margin/VBox/CounterRow/PetalBox/PetalCountLabel

@onready var inventory_button: Button = $TopHUD/HUDRoot/TopRightColumn/ButtonsRow/InventoryButton
@onready var shop_button: Button = $TopHUD/HUDRoot/TopRightColumn/ButtonsRow/ShopButton
@onready var catalog_button: Button = $TopHUD/HUDRoot/TopRightColumn/ButtonsRow/CatalogButton
@onready var settings_button: Button = $TopHUD/HUDRoot/TopRightColumn/ButtonsRow/SettingsButton
@onready var inventory_icon_rect: TextureRect = $TopHUD/HUDRoot/TopRightColumn/ButtonsRow/InventoryButton/IconRect
@onready var shop_icon_rect: TextureRect = $TopHUD/HUDRoot/TopRightColumn/ButtonsRow/ShopButton/IconRect
@onready var catalog_icon_rect: TextureRect = $TopHUD/HUDRoot/TopRightColumn/ButtonsRow/CatalogButton/IconRect
@onready var settings_icon_rect: TextureRect = $TopHUD/HUDRoot/TopRightColumn/ButtonsRow/SettingsButton/IconRect
@onready var hover_caption_panel: PanelContainer = $TopHUD/HUDRoot/TopRightColumn/HoverCaptionPanel
@onready var hover_caption_label: Label = $TopHUD/HUDRoot/TopRightColumn/HoverCaptionPanel/HoverCaptionLabel

@onready var shop_popup: Control = $PopupLayer/ShopPopup
@onready var catalog_popup: Control = $PopupLayer/CatalogPopup
@onready var settings_popup: Control = $PopupLayer/SettingsPopup
@onready var milestone_popup: Control = $PopupLayer/MilestonePopup

var is_showing_puzzle: bool = false
var is_in_main_menu: bool = true

func _ready() -> void:
	var cozy_theme: Theme = COZY.build_theme()
	theme = cozy_theme
	hud_root.theme = cozy_theme
	main_menu.theme = cozy_theme
	for popup: Control in [shop_popup, catalog_popup, settings_popup, milestone_popup]:
		popup.theme = cozy_theme
	
	_apply_hud_textures()
	_setup_icon_button_feedback(inventory_button, "Pots & Seedlings Rack")
	_setup_icon_button_feedback(shop_button, "Pot Shop")
	_setup_icon_button_feedback(catalog_button, "Plant & Pot Catalog")
	_setup_icon_button_feedback(settings_button, "Settings")
	
	switch_screen_button.pressed.connect(_on_switch_screen_pressed)
	inventory_button.pressed.connect(_on_inventory_button_pressed)
	shop_button.pressed.connect(func() -> void:
		AudioManager.play_sfx("ui_click")
		_show_popup(shop_popup)
	)
	catalog_button.pressed.connect(func() -> void:
		AudioManager.play_sfx("ui_click")
		_show_popup(catalog_popup)
	)
	settings_button.pressed.connect(func() -> void:
		AudioManager.play_sfx("ui_click")
		_show_popup(settings_popup)
	)
	
	if main_menu.has_signal("start_game_requested"):
		main_menu.connect("start_game_requested", _on_start_game_from_menu)
	if main_menu.has_signal("open_catalog_requested"):
		main_menu.connect("open_catalog_requested", func() -> void: _show_popup(catalog_popup))
	if main_menu.has_signal("open_settings_requested"):
		main_menu.connect("open_settings_requested", func() -> void: _show_popup(settings_popup))
	
	if settings_popup.has_signal("main_menu_requested"):
		settings_popup.connect("main_menu_requested", _show_main_menu)
	if settings_popup.has_signal("progress_reset_completed"):
		settings_popup.connect("progress_reset_completed", _show_main_menu)
	
	if not GameState.time_phase_changed.is_connected(_on_time_phase_changed):
		GameState.time_phase_changed.connect(_on_time_phase_changed)
	if not GameState.milestone_completed.is_connected(_on_milestone_completed):
		GameState.milestone_completed.connect(_on_milestone_completed)
	if not GameState.inventory_updated.is_connected(_on_inventory_updated):
		GameState.inventory_updated.connect(_on_inventory_updated)
	
	_on_time_phase_changed(GameState.is_day)
	_on_inventory_updated()
	_show_main_menu()

func _apply_hud_textures() -> void:
	var panel_tex: Texture2D = GameDatabase.get_ui_texture("panel_hud_topleft")
	if panel_tex != null:
		hud_bg_tex.texture = panel_tex
		hud_bg_tex.visible = true
		top_left_panel.add_theme_stylebox_override("panel", StyleBoxEmpty.new())
	
	var dew_tex: Texture2D = GameDatabase.get_ui_texture("dewdrop")
	if dew_tex != null:
		dewdrop_icon_tex.texture = dew_tex
		dewdrop_icon_tex.visible = true
		dewdrop_dot.visible = false
	
	var pet_tex: Texture2D = GameDatabase.get_ui_texture("petal")
	if pet_tex != null:
		petal_icon_tex.texture = pet_tex
		petal_icon_tex.visible = true
		petal_dot.visible = false
	
	var sw_tex: Texture2D = GameDatabase.get_ui_texture("switch_screen")
	if sw_tex != null:
		switch_screen_button.icon = null
		switch_screen_icon_rect.texture = sw_tex
		switch_screen_icon_rect.visible = true
	
	var sw_normal: StyleBoxFlat = COZY.make_box(COZY.BUTTON_BG, COZY.BORDER, 2, 10, 5.0)
	sw_normal.content_margin_left = 30.0
	sw_normal.content_margin_right = 10.0
	var sw_hover: StyleBoxFlat = COZY.make_box(COZY.BUTTON_HOVER, COZY.BORDER, 2, 10, 5.0)
	sw_hover.content_margin_left = 30.0
	sw_hover.content_margin_right = 10.0
	var sw_pressed: StyleBoxFlat = COZY.make_box(COZY.BUTTON_PRESSED, COZY.BORDER, 2, 10, 5.0)
	sw_pressed.content_margin_left = 30.0
	sw_pressed.content_margin_right = 10.0
	switch_screen_button.add_theme_stylebox_override("normal", sw_normal)
	switch_screen_button.add_theme_stylebox_override("hover", sw_hover)
	switch_screen_button.add_theme_stylebox_override("pressed", sw_pressed)
	switch_screen_button.add_theme_stylebox_override("hover_pressed", sw_pressed)
	
	# Tombol ikon visual langsung di pojok kanan atas tanpa kotak/kolom latar
	var empty_box: StyleBoxEmpty = StyleBoxEmpty.new()
	for btn: Button in [inventory_button, shop_button, catalog_button, settings_button]:
		btn.text = ""
		btn.flat = true
		btn.add_theme_stylebox_override("normal", empty_box)
		btn.add_theme_stylebox_override("hover", empty_box)
		btn.add_theme_stylebox_override("pressed", empty_box)
		btn.add_theme_stylebox_override("hover_pressed", empty_box)
		btn.add_theme_stylebox_override("focus", empty_box)
	
	inventory_icon_rect.texture = GameDatabase.get_ui_texture("inventory")
	shop_icon_rect.texture = GameDatabase.get_ui_texture("shop")
	catalog_icon_rect.texture = GameDatabase.get_ui_texture("catalog")
	settings_icon_rect.texture = GameDatabase.get_ui_texture("settings")
	
	hover_caption_panel.visible = false

func _setup_icon_button_feedback(btn: Button, _caption: String) -> void:
	btn.pivot_offset = btn.custom_minimum_size * 0.5
	btn.mouse_entered.connect(func() -> void:
		var tw: Tween = create_tween()
		tw.tween_property(btn, "scale", Vector2(1.12, 1.12), 0.10).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	)
	btn.mouse_exited.connect(func() -> void:
		var tw: Tween = create_tween()
		tw.tween_property(btn, "scale", Vector2.ONE, 0.10).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	)
	btn.button_down.connect(func() -> void:
		var tw: Tween = create_tween()
		tw.tween_property(btn, "scale", Vector2(0.92, 0.92), 0.06)
	)
	btn.button_up.connect(func() -> void:
		var tw: Tween = create_tween()
		tw.tween_property(btn, "scale", Vector2(1.08, 1.08), 0.08)
	)

func _process(_delta: float) -> void:
	cycle_progress_bar.value = GameState.get_phase_progress() * 100.0

func _show_main_menu() -> void:
	is_in_main_menu = true
	main_menu.visible = true
	hud_root.visible = false
	screen_container.visible = false

func _on_start_game_from_menu() -> void:
	is_in_main_menu = false
	main_menu.visible = false
	screen_container.visible = true
	hud_root.visible = true
	_apply_screen_visibility()

func _on_switch_screen_pressed() -> void:
	AudioManager.play_sfx("ui_click")
	is_showing_puzzle = not is_showing_puzzle
	_apply_screen_visibility()

func _on_inventory_button_pressed() -> void:
	AudioManager.play_sfx("ui_click")
	if is_showing_puzzle:
		is_showing_puzzle = false
		_apply_screen_visibility()
		if window_display.has_method("set_inventory_shelf_visible"):
			window_display.call("set_inventory_shelf_visible", true)
	else:
		if window_display.has_method("toggle_inventory_shelf"):
			window_display.call("toggle_inventory_shelf")

func _apply_screen_visibility() -> void:
	puzzle_2048.visible = (not is_in_main_menu) and is_showing_puzzle
	window_display.visible = (not is_in_main_menu) and (not is_showing_puzzle)
	if is_showing_puzzle:
		switch_screen_button.text = "To Windowsill"
	else:
		switch_screen_button.text = "To 2048 Grid"

func _on_time_phase_changed(is_day: bool) -> void:
	cycle_phase_label.text = "Day" if is_day else "Night"
	var phase_tex: Texture2D = GameDatabase.get_ui_texture("day" if is_day else "night")
	if phase_tex != null:
		cycle_icon_tex.texture = phase_tex
		cycle_icon_tex.visible = true
		cycle_icon.visible = false
	else:
		cycle_icon_tex.visible = false
		cycle_icon.visible = true
		cycle_icon.color = DAY_ICON_COLOR if is_day else NIGHT_ICON_COLOR

func _on_inventory_updated() -> void:
	dewdrop_count_label.text = "Dewdrops: %d" % GameState.dewdrops
	petal_count_label.text = "Petals: %d" % GameState.petals

func _on_milestone_completed() -> void:
	_show_popup(milestone_popup)

func _show_popup(target_popup: Control) -> void:
	shop_popup.visible = false
	catalog_popup.visible = false
	settings_popup.visible = false
	milestone_popup.visible = false
	target_popup.visible = true
