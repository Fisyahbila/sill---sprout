extends Button

## Objek Embun Pagi (Dewdrop) yang menggunakan sprite icon_dewdrop.png
## dan bisa diklik di Ambang Jendela (Window 2) untuk menambah GameState.dewdrops += 1.

signal collected()

@onready var icon_rect: TextureRect = $IconRect
@onready var fallback_body: ColorRect = $FallbackBody

var _collected_flag: bool = false
var _idle_tween: Tween = null

func _ready() -> void:
	focus_mode = Control.FOCUS_NONE
	pressed.connect(_on_pressed)
	
	var tex: Texture2D = GameDatabase.get_ui_texture("dewdrop")
	if tex != null:
		icon_rect.texture = tex
		icon_rect.visible = true
		fallback_body.visible = false
	else:
		icon_rect.visible = false
		fallback_body.visible = true
	
	_play_spawn_and_idle()

func _play_spawn_and_idle() -> void:
	pivot_offset = size * 0.5
	scale = Vector2(0.15, 0.15)
	modulate.a = 0.0
	var spawn_tw: Tween = create_tween().set_parallel(true)
	spawn_tw.tween_property(self, "scale", Vector2.ONE, 0.24).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	spawn_tw.tween_property(self, "modulate:a", 1.0, 0.18)
	spawn_tw.chain().tween_callback(_start_idle_pulse)

func _start_idle_pulse() -> void:
	if _collected_flag:
		return
	_idle_tween = create_tween().set_loops()
	_idle_tween.tween_property(self, "scale", Vector2(1.10, 1.10), 0.85).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_idle_tween.tween_property(self, "scale", Vector2(0.94, 0.94), 0.85).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)

func _on_pressed() -> void:
	if _collected_flag:
		return
	_collected_flag = true
	disabled = true
	
	if _idle_tween != null and _idle_tween.is_valid():
		_idle_tween.kill()
	
	GameState.dewdrops += 1
	AudioManager.play_sfx("dewdrop")
	GameState.inventory_updated.emit()
	SaveManager.save_game()
	collected.emit()
	
	var tw: Tween = create_tween().set_parallel(true)
	tw.tween_property(self, "scale", Vector2(1.38, 1.38), 0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(self, "position:y", position.y - 22.0, 0.22)
	tw.tween_property(self, "modulate:a", 0.0, 0.22)
	tw.chain().tween_callback(queue_free)

func expire_dewdrop() -> void:
	if _collected_flag:
		return
	_collected_flag = true
	disabled = true
	
	if _idle_tween != null and _idle_tween.is_valid():
		_idle_tween.kill()
	
	var tw: Tween = create_tween().set_parallel(true)
	tw.tween_property(self, "scale", Vector2(0.15, 0.15), 0.25).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	tw.tween_property(self, "modulate:a", 0.0, 0.25)
	tw.chain().tween_callback(queue_free)
