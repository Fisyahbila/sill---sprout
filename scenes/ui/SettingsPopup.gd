extends Control

## Popup Pengaturan (SettingsPopup): Slider/mute volume BGM & SFX,
## tombol Kembali ke Menu Utama, serta tombol Reset Keseluruhan Progres dengan dialog konfirmasi.

signal main_menu_requested()
signal progress_reset_completed()

@onready var bgm_slider: HSlider = $Panel/Margin/VBox/AudioSection/BGMRow/BGMSlider
@onready var bgm_percent_label: Label = $Panel/Margin/VBox/AudioSection/BGMRow/BGMPercentLabel
@onready var bgm_mute_check: CheckButton = $Panel/Margin/VBox/AudioSection/BGMRow/BGMMuteCheck

@onready var sfx_slider: HSlider = $Panel/Margin/VBox/AudioSection/SFXRow/SFXSlider
@onready var sfx_percent_label: Label = $Panel/Margin/VBox/AudioSection/SFXRow/SFXPercentLabel
@onready var sfx_mute_check: CheckButton = $Panel/Margin/VBox/AudioSection/SFXRow/SFXMuteCheck

@onready var reset_button: Button = $Panel/Margin/VBox/ResetSection/ResetButton
@onready var status_label: Label = $Panel/Margin/VBox/ResetSection/StatusLabel
@onready var main_menu_button: Button = $Panel/Margin/VBox/FooterBox/MainMenuButton
@onready var close_button: Button = $Panel/Margin/VBox/FooterBox/CloseButton

@onready var confirm_overlay: Control = $ConfirmOverlay
@onready var confirm_yes_button: Button = $ConfirmOverlay/ConfirmPanel/Margin/VBox/ButtonsBox/ConfirmYesButton
@onready var confirm_no_button: Button = $ConfirmOverlay/ConfirmPanel/Margin/VBox/ButtonsBox/ConfirmNoButton

var _updating_ui: bool = false

func _ready() -> void:
	bgm_slider.focus_mode = Control.FOCUS_NONE
	bgm_mute_check.focus_mode = Control.FOCUS_NONE
	sfx_slider.focus_mode = Control.FOCUS_NONE
	sfx_mute_check.focus_mode = Control.FOCUS_NONE
	reset_button.focus_mode = Control.FOCUS_NONE
	main_menu_button.focus_mode = Control.FOCUS_NONE
	close_button.focus_mode = Control.FOCUS_NONE
	confirm_yes_button.focus_mode = Control.FOCUS_NONE
	confirm_no_button.focus_mode = Control.FOCUS_NONE
	
	bgm_slider.value_changed.connect(_on_bgm_slider_changed)
	bgm_mute_check.toggled.connect(_on_bgm_mute_toggled)
	sfx_slider.value_changed.connect(_on_sfx_slider_changed)
	sfx_mute_check.toggled.connect(_on_sfx_mute_toggled)
	
	reset_button.pressed.connect(_on_reset_button_pressed)
	confirm_yes_button.pressed.connect(_on_confirm_reset_yes)
	confirm_no_button.pressed.connect(func() -> void: confirm_overlay.visible = false)
	main_menu_button.pressed.connect(func() -> void:
		AudioManager.play_sfx("ui_click")
		confirm_overlay.visible = false
		hide()
		main_menu_requested.emit()
	)
	close_button.pressed.connect(func() -> void:
		AudioManager.play_sfx("ui_click")
		confirm_overlay.visible = false
		hide()
	)
	
	visibility_changed.connect(func() -> void:
		if visible:
			confirm_overlay.visible = false
			status_label.text = ""
			status_label.visible = false
			_sync_from_audio_manager()
	)
	_sync_from_audio_manager()

func _input(event: InputEvent) -> void:
	if not is_visible_in_tree():
		return
	if event is InputEventKey:
		var key_event: InputEventKey = event as InputEventKey
		if key_event.keycode in [KEY_UP, KEY_DOWN, KEY_LEFT, KEY_RIGHT]:
			get_viewport().set_input_as_handled()

func _sync_from_audio_manager() -> void:
	if not is_node_ready():
		return
	_updating_ui = true
	bgm_slider.value = round(AudioManager.bgm_volume_linear * 100.0)
	bgm_percent_label.text = "%d%%" % int(bgm_slider.value)
	bgm_mute_check.button_pressed = AudioManager.bgm_muted
	
	sfx_slider.value = round(AudioManager.sfx_volume_linear * 100.0)
	sfx_percent_label.text = "%d%%" % int(sfx_slider.value)
	sfx_mute_check.button_pressed = AudioManager.sfx_muted
	_updating_ui = false

func _on_bgm_slider_changed(val: float) -> void:
	bgm_percent_label.text = "%d%%" % int(val)
	if _updating_ui:
		return
	AudioManager.set_bgm_volume(val / 100.0)
	SaveManager.save_game()

func _on_bgm_mute_toggled(muted: bool) -> void:
	if _updating_ui:
		return
	AudioManager.set_bgm_muted(muted)
	SaveManager.save_game()

func _on_sfx_slider_changed(val: float) -> void:
	sfx_percent_label.text = "%d%%" % int(val)
	if _updating_ui:
		return
	AudioManager.set_sfx_volume(val / 100.0)
	SaveManager.save_game()

func _on_sfx_mute_toggled(muted: bool) -> void:
	if _updating_ui:
		return
	AudioManager.set_sfx_muted(muted)
	SaveManager.save_game()

func _on_reset_button_pressed() -> void:
	confirm_overlay.visible = true

func _on_confirm_reset_yes() -> void:
	confirm_overlay.visible = false
	SaveManager.reset_all_progress()
	status_label.text = "All progress has been reset to the initial state (5 free Terracotta Pots)."
	AudioManager.play_sfx("slide")
	hide()
	progress_reset_completed.emit()
