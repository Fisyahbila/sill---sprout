extends Control

## Layar Awal / Home Screen ("Sill & Sprout" - 1280x720)
## Hanya menampilkan:
## 1. Background Home Screen (res://assets/art/environment/bg_home_screen.png)
## 2. Title Game (res://assets/art/ui/title_game.png)
## 3. 2 Button utama: START dan SETTINGS

signal start_game_requested()
signal open_settings_requested()

const COZY := preload("res://scripts/CozyTheme.gd")

@onready var bg_tex: TextureRect = $BgTex
@onready var title_tex: TextureRect = $TitleTex
@onready var start_button: Button = $ButtonsVBox/StartButton
@onready var settings_button: Button = $ButtonsVBox/SettingsButton

var _title_bob_tween: Tween = null

func _ready() -> void:
	start_button.focus_mode = Control.FOCUS_NONE
	settings_button.focus_mode = Control.FOCUS_NONE
	
	_load_home_assets()
	_apply_button_styles()
	_start_gentle_title_bob()
	
	start_button.pressed.connect(func() -> void:
		AudioManager.play_sfx("ui_click")
		start_game_requested.emit()
	)
	settings_button.pressed.connect(func() -> void:
		AudioManager.play_sfx("ui_click")
		open_settings_requested.emit()
	)

func _input(event: InputEvent) -> void:
	if not is_visible_in_tree():
		return
	if event is InputEventKey:
		var key_event: InputEventKey = event as InputEventKey
		if key_event.keycode in [KEY_UP, KEY_DOWN, KEY_LEFT, KEY_RIGHT]:
			get_viewport().set_input_as_handled()

func _load_home_assets() -> void:
	var home_bg: Texture2D = GameDatabase.get_environment_texture("bg_home_screen")
	if home_bg != null:
		bg_tex.texture = home_bg
		bg_tex.visible = true
	
	var title_img: Texture2D = GameDatabase.get_ui_texture("title_game")
	if title_img != null:
		title_tex.texture = title_img
		title_tex.visible = true

func _apply_button_styles() -> void:
	# Tombol START (aksen sage hangat + border cokelat tegas)
	var start_normal: StyleBoxFlat = COZY.make_box(Color("#B8D4AE"), Color("#4A3728"), 3, 14, 8.0)
	var start_hover: StyleBoxFlat = COZY.make_box(Color("#C9E2BF"), Color("#4A3728"), 3, 14, 8.0)
	var start_pressed: StyleBoxFlat = COZY.make_box(Color("#9FBF95"), Color("#4A3728"), 3, 14, 8.0)
	start_button.add_theme_stylebox_override("normal", start_normal)
	start_button.add_theme_stylebox_override("hover", start_hover)
	start_button.add_theme_stylebox_override("pressed", start_pressed)
	start_button.add_theme_stylebox_override("hover_pressed", start_pressed)
	start_button.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	
	# Tombol SETTINGS (krem hangat + border cokelat lembut)
	var set_normal: StyleBoxFlat = COZY.make_box(COZY.PANEL_BG, COZY.BORDER, 2, 14, 6.0)
	var set_hover: StyleBoxFlat = COZY.make_box(COZY.BUTTON_HOVER, COZY.BORDER, 2, 14, 6.0)
	var set_pressed: StyleBoxFlat = COZY.make_box(COZY.BUTTON_PRESSED, COZY.BORDER, 2, 14, 6.0)
	settings_button.add_theme_stylebox_override("normal", set_normal)
	settings_button.add_theme_stylebox_override("hover", set_hover)
	settings_button.add_theme_stylebox_override("pressed", set_pressed)
	settings_button.add_theme_stylebox_override("hover_pressed", set_pressed)
	settings_button.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	
	_setup_button_hover_scale(start_button)
	_setup_button_hover_scale(settings_button)

func _setup_button_hover_scale(btn: Button) -> void:
	btn.pivot_offset = btn.custom_minimum_size * 0.5
	btn.mouse_entered.connect(func() -> void:
		btn.pivot_offset = btn.size * 0.5
		var tw: Tween = create_tween()
		tw.tween_property(btn, "scale", Vector2(1.04, 1.04), 0.10).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	)
	btn.mouse_exited.connect(func() -> void:
		btn.pivot_offset = btn.size * 0.5
		var tw: Tween = create_tween()
		tw.tween_property(btn, "scale", Vector2.ONE, 0.10).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	)

func _start_gentle_title_bob() -> void:
	var base_y: float = title_tex.position.y
	_title_bob_tween = create_tween().set_loops()
	_title_bob_tween.tween_property(title_tex, "position:y", base_y - 4.0, 2.2).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_title_bob_tween.tween_property(title_tex, "position:y", base_y + 4.0, 2.2).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
