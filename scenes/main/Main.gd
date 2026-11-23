extends Control

## Root utama pengatur Switch-Screen (Window 1 <-> Window 2), TopHUD, dan PopupLayer.

@onready var window_display: Control = $ScreenContainer/WindowDisplay
@onready var puzzle_2048: Control = $ScreenContainer/Puzzle2048

@onready var switch_screen_button: Button = $TopHUD/HUDRoot/SwitchScreenButton
@onready var cycle_phase_label: Label = $TopHUD/HUDRoot/CycleIndicator/CyclePhaseLabel
@onready var cycle_progress_bar: ProgressBar = $TopHUD/HUDRoot/CycleIndicator/CycleProgressBar

@onready var shop_button: Button = $TopHUD/HUDRoot/UtilityButtons/ShopButton
@onready var catalog_button: Button = $TopHUD/HUDRoot/UtilityButtons/CatalogButton
@onready var settings_button: Button = $TopHUD/HUDRoot/UtilityButtons/SettingsButton

@onready var shop_popup: Control = $PopupLayer/ShopPopup
@onready var catalog_popup: Control = $PopupLayer/CatalogPopup
@onready var settings_popup: Control = $PopupLayer/SettingsPopup
@onready var milestone_popup: Control = $PopupLayer/MilestonePopup

var is_showing_puzzle: bool = true

func _ready() -> void:
	switch_screen_button.pressed.connect(_on_switch_screen_pressed)
	shop_button.pressed.connect(func() -> void: _show_popup(shop_popup))
	catalog_button.pressed.connect(func() -> void: _show_popup(catalog_popup))
	settings_button.pressed.connect(func() -> void: _show_popup(settings_popup))
	
	_connect_popup_close_button(shop_popup)
	_connect_popup_close_button(catalog_popup)
	_connect_popup_close_button(settings_popup)
	_connect_popup_close_button(milestone_popup)
	
	if not GameState.time_phase_changed.is_connected(_on_time_phase_changed):
		GameState.time_phase_changed.connect(_on_time_phase_changed)
	if not GameState.milestone_completed.is_connected(_on_milestone_completed):
		GameState.milestone_completed.connect(_on_milestone_completed)
	
	_apply_screen_visibility()
	_on_time_phase_changed(GameState.is_day)

func _process(_delta: float) -> void:
	cycle_progress_bar.value = GameState.get_phase_progress() * 100.0

func _on_switch_screen_pressed() -> void:
	is_showing_puzzle = not is_showing_puzzle
	_apply_screen_visibility()

func _apply_screen_visibility() -> void:
	puzzle_2048.visible = is_showing_puzzle
	window_display.visible = not is_showing_puzzle
	if is_showing_puzzle:
		switch_screen_button.text = "Ke Ambang Jendela (Window 2)"
	else:
		switch_screen_button.text = "Ke Papan 2048 (Window 1)"

func _on_time_phase_changed(is_day: bool) -> void:
	if is_day:
		cycle_phase_label.text = "Pagi"
	else:
		cycle_phase_label.text = "Malam"

func _on_milestone_completed() -> void:
	_show_popup(milestone_popup)

func _show_popup(target_popup: Control) -> void:
	shop_popup.visible = false
	catalog_popup.visible = false
	settings_popup.visible = false
	milestone_popup.visible = false
	target_popup.visible = true

func _connect_popup_close_button(popup: Control) -> void:
	var close_btn: Button = popup.get_node_or_null("Panel/CloseButton") as Button
	if close_btn != null and not close_btn.pressed.is_connected(popup.hide):
		close_btn.pressed.connect(popup.hide)
