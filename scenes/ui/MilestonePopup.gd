extends Control

## Popup Milestone ("Window Garden Complete"): Muncul sekali saat ke-5 spesies tanaman (mekar penuh)
## dan ke-5 jenis pot berhasil dikoleksi, lalu permainan tetap berlanjut (endless).

@onready var close_button: Button = $Panel/Margin/VBox/CloseButton

func _ready() -> void:
	close_button.focus_mode = Control.FOCUS_NONE
	close_button.pressed.connect(hide)
	visibility_changed.connect(func() -> void:
		if visible:
			AudioManager.play_sfx("chime")
			SaveManager.save_game()
	)

func _input(event: InputEvent) -> void:
	if not is_visible_in_tree():
		return
	if event is InputEventKey:
		var key_event: InputEventKey = event as InputEventKey
		if key_event.keycode in [KEY_UP, KEY_DOWN, KEY_LEFT, KEY_RIGHT]:
			get_viewport().set_input_as_handled()
